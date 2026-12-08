# Cambios normativos de SDD v1.0 a v1.1

07-12-2026. Se incorporaron las dos excepciones temporales aprobadas. Los números de línea se refieren a la SDD v1.0, con SHA-256 `17c59b2a3cd81f067cfc27f2d6e77e7997e1e9033c41ca17b262aaa2b6b9446d`. Se conservan los identificadores, los límites y las garantías ajenas a ARQ-07.

## Línea 3

**Anterior**

> **Versión:** 1.0

**Vigente**

> **Versión:** 1.1

## Línea 49

**Anterior**

> - Recuperación manual después de perder la conexión o cerrar la aplicación; conservación temporal de parciales y checkpoints durante un máximo de 24 horas, con verificación de bloques y SHA-256 final.

**Vigente**

> - Recuperación manual después de perder la conexión o cerrar la aplicación, con verificación de bloques y SHA-256 final. La vigencia para continuar y la retención privada de parciales se rigen por RN-16.

## Línea 64

**Anterior**

> - El límite aprobado de 500 MiB se aplica a cada archivo (524 288 000 bytes). Se aprueban hasta 10 archivos y 1 GiB por lote, hasta 10 lotes salientes pendientes además de uno activo y una vigencia QR de 120 s. Se aprueban también hasta 10 contextos suspendidos y 1 GiB de parciales por dispositivo. El tamaño de bloque de referencia será 1 MiB, sujeto a ratificación técnica en arquitectura/API. Los tiempos de espera restantes de §10 siguen sujetos a revisión. Ninguno de estos valores constituye una medición realizada. El máximo de 24 horas se cuenta desde cada suspensión efectiva; los intentos fallidos, la espera en cola y los reinicios no lo renuevan.

**Vigente**

> - El límite aprobado de 500 MiB se aplica a cada archivo (524 288 000 bytes). Se aprueban hasta 10 archivos y 1 GiB por lote, hasta 10 lotes salientes pendientes además de uno activo y una vigencia QR de 120 s. Se aprueban también hasta 10 contextos suspendidos y 1 GiB de parciales por dispositivo. El tamaño de bloque de referencia será 1 MiB, sujeto a ratificación técnica en arquitectura/API. Los tiempos de espera restantes de §10 siguen sujetos a revisión. Ninguno de estos valores constituye una medición realizada. El plazo para continuar se rige por RN-16. Los parciales retenidos con vigencia indeterminada cuentan en los límites de contextos suspendidos y de almacenamiento.

## Línea 108

**Anterior**

> | RF-18 | Registro de historial | Se registra cada lote encolado o recibido, dirección, fecha, dispositivo, manifiesto, estado global y estado y métricas de cada archivo. Los lotes autorizados suspendidos conservan el checkpoint y vencimiento; los cierres inesperados se reconcilian sin declarar éxito sin evidencia persistida. Se distinguen bytes únicos confirmados, bytes reenviados y tiempos activos y de suspensión cuando se pueden medir. |

**Vigente**

> | RF-18 | Registro de historial | Se registra cada lote encolado o recibido, dirección, fecha, dispositivo, manifiesto, estado global y estado y métricas de cada archivo. Los lotes autorizados suspendidos conservan el checkpoint y el vencimiento cuando pueda fijarse; los cierres inesperados se reconcilian sin declarar éxito sin evidencia persistida. Se distinguen bytes únicos confirmados, bytes reenviados y tiempos activos y de suspensión cuando se pueden medir. |

## Línea 116

**Anterior**

> | RF-26 | Reanudación manual segura | Tras pausa, desconexión o cierre, el emisor puede solicitar continuar el mismo lote dentro de su vigencia, incluso después de reiniciar. El receptor puede pedir al emisor que lo reanude, sin iniciar por sí solo el envío de contenido. Al llegar su turno se exige nueva conexión TLS con la misma identidad emparejada, autorización explícita del receptor para continuar el manifiesto original, sesión nueva no reutilizable, fuente original accesible y con tamaño y SHA-256 coincidentes, espacio disponible y validación del checkpoint receptor. No se reenvían archivos confirmados ni bloques válidos; se continúa desde el offset confirmado por el receptor. Si falta contexto, expira, cambia el original, se pierde confianza o hay corrupción, se bloquea la recuperación y se ofrece un lote nuevo con consentimiento nuevo. Si un permiso de fuente se pierde tras reiniciar, se permite volver a seleccionar el mismo contenido y verificarlo antes de continuar. |

**Vigente**

> | RF-26 | Reanudación manual segura | Tras pausa, desconexión o cierre, el emisor puede solicitar continuar el mismo lote dentro de su vigencia, incluso después de reiniciar. El receptor puede pedir al emisor que lo reanude, sin iniciar por sí solo el envío de contenido. Al llegar su turno se exige nueva conexión TLS con la misma identidad emparejada, autorización explícita del receptor para continuar el manifiesto original, sesión nueva no reutilizable, fuente original accesible y con tamaño y SHA-256 coincidentes, espacio disponible y validación del checkpoint receptor. Cada extremo comprueba la vigencia de su contexto local. La vigencia indeterminada bloquea la continuación mientras persista. No se reenvían archivos confirmados ni bloques válidos; se continúa desde el offset confirmado por el receptor. Si falta contexto, expira, cambia el original, se pierde confianza o hay corrupción, se bloquea la recuperación y se ofrece un lote nuevo con consentimiento nuevo. Si un permiso de fuente se pierde tras reiniciar, se permite volver a seleccionar el mismo contenido y verificarlo antes de continuar. |

## Línea 117

**Anterior**

> | RF-27 | Checkpoints y conservación temporal | Cada bloque tiene posición, longitud y hash verificable conforme al manifiesto autenticado. El receptor confirma un bloque solo después de comprobarlo y persistir bytes y checkpoint coherentes; al recuperar se valida el prefijo contra hashes esperados autenticados, se reconcilia longitud y se descarta cualquier cola de bytes no confirmada. El offset receptor validado es la autoridad; no se confía en un offset remoto sin verificar sus límites y correspondencia con el original. Se conservan parciales privados y contexto de recuperación hasta 24 h desde la suspensión, con vencimiento persistente que no se amplía por reintentos o reinicios; una nueva suspensión después de una reanudación efectiva inicia un nuevo plazo. Al expirar, cancelar o detectar corrupción se invalidan permisos y se limpian parciales locales; si la app está cerrada, se limpia en el próximo inicio antes de admitir reanudación. Los archivos confirmados nunca se borran por esa limpieza. |

**Vigente**

> | RF-27 | Checkpoints y conservación temporal | Cada bloque tiene posición, longitud y hash verificable conforme al manifiesto autenticado. El receptor confirma un bloque solo después de comprobarlo y persistir bytes y checkpoint coherentes; al recuperar se valida el prefijo contra hashes esperados autenticados, se reconcilia longitud y se descarta cualquier cola de bytes no confirmada. El offset receptor validado es la autoridad; no se confía en un offset remoto sin verificar sus límites y correspondencia con el original. La aplicación persiste evidencia temporal válida y los vencimientos fijados conforme a RN-16. Los parciales permanecen privados. Al verificar la expiración o invalidez del contexto, o al cancelar o revocar la confianza, se invalidan permisos y se limpian parciales locales; si la app está cerrada, se limpia en el próximo inicio antes de admitir reanudación. Los archivos confirmados nunca se borran por esa limpieza. |

## Línea 191

**Anterior**

> 1. Tras una pausa o interrupción, incluido el cierre de una o ambas aplicaciones, el usuario abre LocalDrop y consulta el lote recuperable, sus archivos confirmados, el checkpoint disponible y su vencimiento.

**Vigente**

> 1. Tras una pausa o interrupción, incluido el cierre de una o ambas aplicaciones, el usuario consulta el lote, sus archivos confirmados, el checkpoint disponible y el vencimiento exacto o estimado. Si la vigencia es indeterminada, se informa el motivo del bloqueo y se ofrece cancelar definitivamente.

## Línea 194

**Anterior**

> 4. El emisor comprueba el contenido original mediante tamaño y SHA-256; si perdió acceso, el usuario puede seleccionar de nuevo un archivo idéntico. El receptor valida espacio, vencimiento, prefijo y checkpoint durable contra los hashes esperados. Si hay bytes sin confirmar, se descartan.

**Vigente**

> 4. El emisor comprueba el contenido original mediante tamaño y SHA-256; si perdió acceso, el usuario puede seleccionar de nuevo un archivo idéntico. Cada extremo verifica la vigencia de su contexto local. El receptor valida espacio, prefijo y checkpoint durable contra los hashes esperados. Si hay bytes sin confirmar, se descartan.

## Línea 196

**Anterior**

> 6. Si el receptor está ocupado o no disponible, se espera una acción manual dentro de la vigencia. Si rechaza la continuación, el contexto es inválido, se detecta corrupción o vence el plazo, no se transmite contenido; se termina la recuperación y se limpian parciales según corresponda. Si solo se pierde conectividad durante la negociación, el lote sigue recuperable mientras sea válido.

**Vigente**

> 6. Si el receptor está ocupado o no disponible, se espera una acción manual dentro de la vigencia. Si la vigencia es indeterminada, se bloquea la continuación y se aplica la retención de RN-16. Si rechaza la continuación, el contexto es inválido, se detecta corrupción o vence el plazo, no se transmite contenido; se termina la recuperación y se limpian parciales según corresponda. Si solo se pierde conectividad durante la negociación, el lote sigue recuperable mientras sea válido.

## Línea 244

**Anterior**

> | RN-16 | El plazo máximo de recuperación es 24 h desde cada suspensión efectiva. Solo una nueva suspensión después de una reanudación efectiva puede iniciar otro plazo. La aplicación no debe aceptar recuperación vencida ni extenderla por reinicios, intentos fallidos o espera en cola. La eliminación física se efectúa al vencer si está abierta, o en el siguiente inicio antes de continuar; no se promete ejecución en segundo plano. |

**Vigente**

> | RN-16 | Con un instante fiable de suspensión efectiva, el vencimiento se fija exactamente 24 h después. Tras un cierre inesperado sin ese instante, el vencimiento estimado se fija 24 h después de la última evidencia durable válida de actividad. Se informa que el tiempo disponible puede ser menor a 24 h desde el cierre real. El vencimiento fijado se conserva durante reinicios, espera en cola, negociaciones e intentos fallidos. Solo una reanudación efectiva seguida de otra suspensión permite otro plazo. Las reglas de comprobación local y limpieza se detallan debajo. |

## Línea 262

**Anterior**

> | RNF-09 | Usabilidad | La interfaz permanece operable durante las tareas de red, muestra estados y errores comprensibles, distingue pausar, reanudar y cancelar definitivamente, informa del vencimiento y de los datos recuperables y no depende únicamente del color para comunicar resultados. |

**Vigente**

> | RNF-09 | Usabilidad | La interfaz permanece operable durante las tareas de red, muestra estados y errores comprensibles, distingue pausar, reanudar y cancelar definitivamente, informa de los datos recuperables y del vencimiento exacto o estimado. Con vigencia indeterminada, explica el bloqueo y ofrece la cancelación definitiva. La interfaz evita depender únicamente del color para comunicar resultados. |

## Línea 263

**Anterior**

> | RNF-10 | Persistencia | Historial, preferencias, manifiesto y checkpoints recuperables se conservan tras reinicio. Los bytes confirmados deben tener correspondencia con datos duraderos; se reconcilian inconsistencias y temporales antes de aceptar una continuación. Los lotes ordinarios en espera no se restauran automáticamente; los autorizados válidos se ofrecen para reanudación manual, nunca se transmiten solos. No se declaran éxitos falsos. |

**Vigente**

> | RNF-10 | Persistencia | Historial, preferencias, manifiesto, checkpoints recuperables, evidencia temporal y vencimientos fijados se conservan tras reinicio. Los bytes confirmados deben tener correspondencia con datos duraderos; se reconcilian inconsistencias y temporales antes de aceptar una continuación. Los lotes ordinarios en espera no se restauran automáticamente; los autorizados válidos se ofrecen para reanudación manual, nunca se transmiten solos. No se declaran éxitos falsos. |

## Línea 279

**Anterior**

> | Checkpoint de recuperación | Identificadores de lote y archivo, identidad remota vinculada, referencia privada al temporal en receptor y a fuente accesible en emisor, offset confirmado, tamaño de bloque y evidencia de bloques verificados, fecha de suspensión y expiración, estado de confirmación/cancelación. No contiene permisos de sesión reutilizables. |

**Vigente**

> | Checkpoint de recuperación | Identificadores de lote y archivo, identidad remota vinculada, referencia privada al temporal en receptor y a fuente accesible en emisor, offset confirmado, tamaño de bloque y evidencia de bloques verificados, instante de suspensión si es fiable, evidencia durable de actividad, tipo de referencia y vencimiento si puede fijarse, estado de confirmación/cancelación. No contiene permisos de sesión reutilizables. |

## Línea 322

**Anterior**

> | Wi-Fi se pierde y vuelve | No transmitir automáticamente; ofrecer recuperación manual dentro de 24 h. |

**Vigente**

> | Wi-Fi se pierde y vuelve | No transmitir automáticamente; ofrecer recuperación manual si la vigencia se puede comprobar conforme a RN-16. |

## Línea 327

**Anterior**

> | Vencimiento estando la app cerrada | Rechazar recuperación y limpiar al abrir antes de aceptar nuevos intentos. |

**Vigente**

> | Vencimiento estando la app cerrada | Al abrir, rechazar la recuperación y limpiar si se comprueba la expiración. Si la vigencia es indeterminada, mantener la continuación bloqueada y aplicar la retención privada de RN-16. |

## Línea 357

**Anterior**

> | AC-21 | Simular vencimiento de 24 h mediante reloj de prueba, incluido cierre y reapertura; comprobar que no se extiende por intentos fallidos, reinicios o espera en cola, no se reanuda al vencer, se limpian parciales y se mantienen archivos confirmados. Verificar por separado que una reanudación efectiva seguida de una nueva suspensión inicia un nuevo plazo. | RF-27, RN-16, RNF-14 |

**Vigente**

> | AC-21 | Con relojes de prueba, comprobar vencimiento exacto tras suspensión registrada y estimado tras cierre abrupto sin instante fiable. Verificar el aviso de estimación, la conservación del plazo por reinicios, cola, negociación e intentos fallidos y que solo reanudar efectivamente y volver a suspender inicia otro plazo. Comprobar vigencia por extremo, bloqueo y retención privada dentro de las cuotas cuando la vigencia sea indeterminada. Demostrar cancelación y limpieza cuando se comprueba la expiración o invalidez, sin borrar confirmados. Al volver a poder comprobar la vigencia, verificar el mismo vencimiento. | RF-26, RF-27, RN-16, RNF-09, RNF-10, RNF-14 |

## Precisiones nuevas después de la tabla de reglas

La versión anterior no contenía estos dos párrafos complementarios de RN-16.

> **Comprobación temporal local (RN-16).** Cada extremo usa su propio reloj civil del sistema y conserva los instantes en UTC. Se aplican comprobaciones básicas, como detectar una hora actual anterior a una evidencia durable que deba precederla. Un cambio de zona horaria por sí solo afecta a la presentación. La fiabilidad del reloj del dispositivo condiciona la comprobación, que puede pasar por alto cambios o manipulaciones. El sistema opera offline, sin NTP, verificación externa ni mecanismos criptográficos o avanzados para reconstruir el tiempo. Un valor temporal remoto no amplía el vencimiento local.
>
>
>
> **Vigencia lógica y retención física (RN-16).** Si falta evidencia válida o una inconsistencia impide comprobar la vigencia, se bloquea la continuación. Se conservan en privado el prefijo propio validado y la evidencia mínima. Cada contexto retenido cuenta en los 10 permitidos y sus bytes cuentan en el límite de 1 GiB por dispositivo. El usuario puede cancelar definitivamente para eliminar el parcial. La retención puede superar 24 h e incluso prolongarse indefinidamente si la vigencia sigue indeterminada y el usuario no cancela. No concede permiso. Cuando vuelve a ser posible comprobar la vigencia, se evalúa el mismo vencimiento fijado, sin renovarlo. Se limpia el parcial propio al comprobar expiración o ante cancelación, revocación o invalidez demostrada. Si la app está cerrada, se reconcilia al abrir antes de admitir una continuación. Se preservan los archivos confirmados y los demás parciales válidos.

RF-25, RNF-06, RNF-14 y AC-22 conservan su texto. La pausa registra el instante conocido. Los tiempos de fase, la privacidad, la limpieza por expiración comprobada y las cuotas se mantienen. La vigencia indeterminada califica la posibilidad de continuar y conserva los estados de lote existentes.
