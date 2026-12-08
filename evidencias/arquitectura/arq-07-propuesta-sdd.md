# ARQ-07 · Propuesta de cambios en SDD v1.0

**Estado** pendiente de aprobación normativa expresa. La política D está aprobada como decisión de arquitectura. Este documento propone cambios de comportamiento para una edición posterior de la [SDD vigente](../../spec/spec.md).

Decisiones a aprobar por separado:

1. **Vencimiento estimado** tras cierre abrupto cuando se desconoce el instante efectivo. En este caso excepcional el usuario puede disponer de menos de 24 h desde el cierre real.
2. **Retención física con vigencia indeterminada**. Mantener privado el prefijo validado propio y la evidencia mínima, contando contra las cuotas, con continuación bloqueada, hasta comprobar expiración o proceder a cancelación, revocación o invalidez demostrada. La retención puede durar más de 24 h cuando el reloj sigue sin permitir una conclusión fiable. Conserva datos que todavía podrían ser recuperables, con coste de espacio y privacidad. Borrar de inmediato podría destruir datos aún vigentes. Un tope adicional de borrado requiere otra decisión funcional.

Las referencias corresponden a las líneas de la SDD v1.0 con SHA-256 `17c59b2a3cd81f067cfc27f2d6e77e7997e1e9033c41ca17b262aaa2b6b9446d`.

## §4.1 · Alcance · línea 49

**Texto anterior**

> - Recuperación manual después de perder la conexión o cerrar la aplicación; conservación temporal de parciales y checkpoints durante un máximo de 24 horas, con verificación de bloques y SHA-256 final.

**Texto propuesto**

> - Recuperación manual después de perder la conexión o cerrar la aplicación, con parciales y checkpoints privados conforme a la vigencia y limpieza de RN-16, verificación de bloques y SHA-256 final.

## §4.3 · Supuestos y restricciones · línea 64

**Texto anterior**

> - El límite aprobado de 500 MiB se aplica a cada archivo (524 288 000 bytes). Se aprueban hasta 10 archivos y 1 GiB por lote, hasta 10 lotes salientes pendientes además de uno activo y una vigencia QR de 120 s. Se aprueban también hasta 10 contextos suspendidos y 1 GiB de parciales por dispositivo. El tamaño de bloque de referencia será 1 MiB, sujeto a ratificación técnica en arquitectura/API. Los tiempos de espera restantes de §10 siguen sujetos a revisión. Ninguno de estos valores constituye una medición realizada. El máximo de 24 horas se cuenta desde cada suspensión efectiva; los intentos fallidos, la espera en cola y los reinicios no lo renuevan.

**Texto propuesto**

> - El límite aprobado de 500 MiB se aplica a cada archivo (524 288 000 bytes). Se aprueban hasta 10 archivos y 1 GiB por lote, hasta 10 lotes salientes pendientes además de uno activo y una vigencia QR de 120 s. Se aprueban también hasta 10 contextos suspendidos y 1 GiB de parciales por dispositivo. El tamaño de bloque de referencia será 1 MiB, sujeto a ratificación técnica en arquitectura/API. Los tiempos de espera restantes de §10 siguen sujetos a revisión. Ninguno de estos valores constituye una medición realizada. El plazo máximo de 24 horas se cuenta desde la suspensión efectiva conocida o, para un cierre inesperado sin instante fiable, desde la referencia conservadora definida en RN-16. Los intentos fallidos, la espera en cola y los reinicios no lo renuevan.

## RF-26 · Vigencia local en ambas partes · línea 116

**Texto anterior**

> | RF-26 | Reanudación manual segura | Tras pausa, desconexión o cierre, el emisor puede solicitar continuar el mismo lote dentro de su vigencia, incluso después de reiniciar. El receptor puede pedir al emisor que lo reanude, sin iniciar por sí solo el envío de contenido. Al llegar su turno se exige nueva conexión TLS con la misma identidad emparejada, autorización explícita del receptor para continuar el manifiesto original, sesión nueva no reutilizable, fuente original accesible y con tamaño y SHA-256 coincidentes, espacio disponible y validación del checkpoint receptor. No se reenvían archivos confirmados ni bloques válidos; se continúa desde el offset confirmado por el receptor. Si falta contexto, expira, cambia el original, se pierde confianza o hay corrupción, se bloquea la recuperación y se ofrece un lote nuevo con consentimiento nuevo. Si un permiso de fuente se pierde tras reiniciar, se permite volver a seleccionar el mismo contenido y verificarlo antes de continuar. |

**Texto propuesto**

> | RF-26 | Reanudación manual segura | Tras pausa, desconexión o cierre, el emisor puede solicitar continuar el mismo lote dentro de su vigencia, incluso después de reiniciar. El receptor puede pedir al emisor que lo reanude, sin iniciar por sí solo el envío de contenido. Al llegar su turno se exige nueva conexión TLS con la misma identidad emparejada, autorización explícita del receptor para continuar el manifiesto original, sesión nueva no reutilizable, fuente original accesible y con tamaño y SHA-256 coincidentes, espacio disponible y validación del checkpoint receptor. Cada extremo comprueba la vigencia de su propio contexto. Si la vigencia es indeterminada se bloquea la continuación mientras persista esa condición. No se reenvían archivos confirmados ni bloques válidos; se continúa desde el offset confirmado por el receptor. Si falta contexto, expira, cambia el original, se pierde confianza o hay corrupción, se bloquea la recuperación y se ofrece un lote nuevo con consentimiento nuevo. Si un permiso de fuente se pierde tras reiniciar, se permite volver a seleccionar el mismo contenido y verificarlo antes de continuar. |

## RF-27 · Evidencia y conservación temporal · línea 117

**Texto anterior**

> | RF-27 | Checkpoints y conservación temporal | Cada bloque tiene posición, longitud y hash verificable conforme al manifiesto autenticado. El receptor confirma un bloque solo después de comprobarlo y persistir bytes y checkpoint coherentes; al recuperar se valida el prefijo contra hashes esperados autenticados, se reconcilia longitud y se descarta cualquier cola de bytes no confirmada. El offset receptor validado es la autoridad; no se confía en un offset remoto sin verificar sus límites y correspondencia con el original. Se conservan parciales privados y contexto de recuperación hasta 24 h desde la suspensión, con vencimiento persistente que no se amplía por reintentos o reinicios; una nueva suspensión después de una reanudación efectiva inicia un nuevo plazo. Al expirar, cancelar o detectar corrupción se invalidan permisos y se limpian parciales locales; si la app está cerrada, se limpia en el próximo inicio antes de admitir reanudación. Los archivos confirmados nunca se borran por esa limpieza. |

**Texto propuesto**

> | RF-27 | Checkpoints y conservación temporal | Cada bloque tiene posición, longitud y hash verificable conforme al manifiesto autenticado. El receptor confirma un bloque solo después de comprobarlo y persistir bytes y checkpoint coherentes; al recuperar se valida el prefijo contra hashes esperados autenticados, se reconcilia longitud y se descarta cualquier cola de bytes no confirmada. El offset receptor validado es la autoridad; no se confía en un offset remoto sin verificar sus límites y correspondencia con el original. Se conservan el parcial privado y el contexto conforme a RN-16. Persistir la evidencia temporal y el vencimiento con su origen cuando pueda determinarse. Solo una nueva suspensión después de una reanudación efectiva acreditada inicia otro plazo. Al comprobar la expiración, cancelar o detectar corrupción se invalidan permisos y se limpian parciales locales; si la app está cerrada, se limpia en el próximo inicio antes de admitir reanudación. Los archivos confirmados nunca se borran por esa limpieza. |

## FL-08 · Presentación y validación · líneas 191, 194, 196

**Texto anterior**

> 1. Tras una pausa o interrupción, incluido el cierre de una o ambas aplicaciones, el usuario abre LocalDrop y consulta el lote recuperable, sus archivos confirmados, el checkpoint disponible y su vencimiento.
>
> 4. El emisor comprueba el contenido original mediante tamaño y SHA-256; si perdió acceso, el usuario puede seleccionar de nuevo un archivo idéntico. El receptor valida espacio, vencimiento, prefijo y checkpoint durable contra los hashes esperados. Si hay bytes sin confirmar, se descartan.
>
> 6. Si el receptor está ocupado o no disponible, se espera una acción manual dentro de la vigencia. Si rechaza la continuación, el contexto es inválido, se detecta corrupción o vence el plazo, no se transmite contenido; se termina la recuperación y se limpian parciales según corresponda. Si solo se pierde conectividad durante la negociación, el lote sigue recuperable mientras sea válido.

**Texto propuesto**

> 1. Tras una pausa o interrupción, incluido el cierre de una o ambas aplicaciones, el usuario consulta el lote, sus archivos confirmados y el checkpoint disponible. Si se conoce el vencimiento, se muestra como exacto o estimado. Una vigencia indeterminada se informa como bloqueo temporal.
>
> 4. El emisor comprueba el contenido original mediante tamaño y SHA-256 y puede seleccionar un archivo idéntico si perdió acceso. Cada extremo valida su vigencia local. El receptor valida espacio, prefijo y checkpoint durable contra los hashes esperados y descarta el exceso sin confirmar.
>
> 6. Si el receptor está ocupado o no disponible, se espera una acción manual dentro de la vigencia. Ante vigencia indeterminada, se bloquea continuar y se conserva el parcial en las condiciones de RN-16. Si se confirma expiración, rechazo definitivo, corrupción o invalidez del contexto, se termina la recuperación y se limpian los parciales según corresponda. Una pérdida de conectividad durante la negociación conserva el contexto mientras siga válido.

## RN-16 · Plazo conocido, estimación y limpieza indeterminada · línea 244

**Texto anterior**

> | RN-16 | El plazo máximo de recuperación es 24 h desde cada suspensión efectiva. Solo una nueva suspensión después de una reanudación efectiva puede iniciar otro plazo. La aplicación no debe aceptar recuperación vencida ni extenderla por reinicios, intentos fallidos o espera en cola. La eliminación física se efectúa al vencer si está abierta, o en el siguiente inicio antes de continuar; no se promete ejecución en segundo plano. |

**Texto propuesto**

> | RN-16 | Cuando exista evidencia fiable de la suspensión efectiva, el plazo vence 24 h después de ese instante. Cuando el instante de suspensión efectiva no pueda determinarse de forma fiable debido a un cierre inesperado, el vencimiento se calculará conservadoramente desde la última evidencia durable de actividad válida. En esta situación excepcional, el plazo disponible podrá ser inferior a 24 horas. La aplicación informará al usuario de esta circunstancia y nunca ampliará el plazo por reinicios, espera en cola, negociaciones sin reanudación efectiva o intentos fallidos. Solo una nueva suspensión después de reanudación efectiva acreditada permite otro plazo. La vigencia indeterminada bloquea la continuación. En ese caso se permite retener en privado solo el prefijo validado propio y la evidencia mínima dentro de las cuotas aprobadas, aunque la retención física supere las 24 h, mientras no pueda demostrarse el vencimiento. Se permite la cancelación explícita. Se limpian los parciales propios al verificar expiración, o al cancelar, revocar o demostrar invalidez, sin borrar confirmados ni otras recuperaciones válidas. Si la app está cerrada, se aplica al siguiente inicio antes de admitir continuaciones. La limpieza no requiere actividad en segundo plano. |

## RNF-09 · Aviso al usuario · línea 262

**Texto anterior**

> | RNF-09 | Usabilidad | La interfaz permanece operable durante las tareas de red, muestra estados y errores comprensibles, distingue pausar, reanudar y cancelar definitivamente, informa del vencimiento y de los datos recuperables y no depende únicamente del color para comunicar resultados. |

**Texto propuesto**

> | RNF-09 | Usabilidad | La interfaz permanece operable durante las tareas de red, muestra estados y errores comprensibles, distingue pausar, reanudar y cancelar definitivamente, informa de los datos recuperables y presenta el vencimiento como exacto, estimado o de vigencia indeterminada. Si es estimado avisa que el plazo disponible puede ser menor. Si la vigencia es indeterminada informa del bloqueo y permite cancelar y no depende únicamente del color para comunicar resultados. |

## RNF-10 · Evidencia tras reinicio · línea 263

**Texto anterior**

> | RNF-10 | Persistencia | Historial, preferencias, manifiesto y checkpoints recuperables se conservan tras reinicio. Los bytes confirmados deben tener correspondencia con datos duraderos; se reconcilian inconsistencias y temporales antes de aceptar una continuación. Los lotes ordinarios en espera no se restauran automáticamente; los autorizados válidos se ofrecen para reanudación manual, nunca se transmiten solos. No se declaran éxitos falsos. |

**Texto propuesto**

> | RNF-10 | Persistencia | Historial, preferencias, manifiesto, evidencia temporal, vencimientos fijados y checkpoints recuperables se conservan tras reinicio. Los bytes confirmados deben tener correspondencia con datos duraderos; se reconcilian inconsistencias y temporales antes de aceptar una continuación. Los lotes ordinarios en espera no se restauran automáticamente; los autorizados válidos se ofrecen para reanudación manual, nunca se transmiten solos. No se declaran éxitos falsos. |

## §11 · Información persistente · línea 279

**Texto anterior**

> | Checkpoint de recuperación | Identificadores de lote y archivo, identidad remota vinculada, referencia privada al temporal en receptor y a fuente accesible en emisor, offset confirmado, tamaño de bloque y evidencia de bloques verificados, fecha de suspensión y expiración, estado de confirmación/cancelación. No contiene permisos de sesión reutilizables. |

**Texto propuesto**

> | Checkpoint de recuperación | Identificadores de lote y archivo, identidad remota vinculada, referencia privada al temporal en receptor y a fuente accesible en emisor, offset confirmado, tamaño de bloque y evidencia de bloques verificados, instante de suspensión si se conoce, referencia conservadora si se infiere, origen y fiabilidad de la evidencia temporal, generación causal, motivo y vencimiento fijado, estado de confirmación/cancelación. No contiene permisos de sesión reutilizables. |

## §12 · Vencimiento con la app cerrada · línea 327

**Texto anterior**

> | Vencimiento estando la app cerrada | Rechazar recuperación y limpiar al abrir antes de aceptar nuevos intentos. |

**Texto propuesto**

> | Vencimiento estando la app cerrada | Rechazar recuperación y limpiar al abrir cuando pueda verificarse el vencimiento. Si la vigencia es indeterminada, bloquear la continuación y aplicar la retención privada y limpieza de RN-16. |

## AC-21 · Criterio de aceptación con relojes de prueba · línea 357

**Texto anterior**

> | AC-21 | Simular vencimiento de 24 h mediante reloj de prueba, incluido cierre y reapertura; comprobar que no se extiende por intentos fallidos, reinicios o espera en cola, no se reanuda al vencer, se limpian parciales y se mantienen archivos confirmados. Verificar por separado que una reanudación efectiva seguida de una nueva suspensión inicia un nuevo plazo. | RF-27, RN-16, RNF-14 |

**Texto propuesto**

> | AC-21 | Con relojes y archivos sintéticos, comprobar 24 h exactas desde una suspensión registrada, y estimación conservadora informada tras cierre abrupto según RN-16. Verificar que reapertura, cola, negociación e intentos fallidos mantienen el vencimiento, y que solo reanudación efectiva seguida de suspensión permite un plazo nuevo. Comprobar vigencia local en ambos extremos aun con relojes distintos, bloqueo de la continuación ante vigencia indeterminada y limpieza al comprobar expiración o cancelar, sin borrar confirmados. | RF-26, RF-27, RN-16, RNF-09, RNF-10, RNF-14 |

## Referencias que conservan su texto

- **RF-25**, línea 115. Una pausa registrada conserva su instante fiable, prefijo y archivos ya confirmados. Se presenta como vencimiento exacto.
- **RNF-06**, línea 259. Siguen vigentes los temporizadores por fase y el transcurso del plazo durante cola e intentos fallidos. Los 30 s de heartbeat son un candidato técnico independiente.
- **RNF-14**, línea 267. Se conservan integridad, parcial privado y limpieza al comprobar la expiración conforme a RN-16.
- **AC-22**, línea 358. Se conservan FIFO, liberación de turno y los límites existentes, que incluyen el parcial y contexto retenidos bajo la segunda propuesta.
- **§9.1**, líneas 204–223. Exacta, estimada e indeterminada califican el vencimiento y sus acciones. La política D no añade estados de lote ni permite reabrir terminales.

Los [14 escenarios suplementarios](arq-07-escenarios-propuestos.feature) se revisarán con estas excepciones antes de incorporarlos a la especificación de aceptación.
