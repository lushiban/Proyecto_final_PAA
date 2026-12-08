# Registro de cambios normativos de SDD v1.1 a v1.2

Las únicas variaciones de texto normativo se muestran a continuación. Los 102 identificadores se conservan.

## RF-02

Decisión autorizante API-04. Justificación y contrato en la [matriz de cierre](matriz-cierre.md). BDD actual en las líneas 26, 42, 52, 59.

### Anterior

> | RF-02 | Nombre y visibilidad | El usuario puede modificar el nombre visible y activar/desactivar la disponibilidad. Al desactivarla no se anuncian ni aceptan nuevas solicitudes ni se emiten QR nuevos; los QR previos se invalidan. Una operación activa continúa salvo cancelación explícita. Los cambios se conservan. |

### Nuevo

> | RF-02 | Nombre y visibilidad | El usuario modifica nombre y disponibilidad. Ocultar suprime anuncios y QR, invalida QR previos y bloquea contacto público, emparejamientos, ofertas y continuaciones nuevas. Una operación activa continúa y conserva su control necesario. Los pares con identidad bilateral vigente pueden comunicar o procesar cancelaciones atribuibles de operaciones conocidas, incluso suspendidas, conforme a RF-14. Se conserva la configuración. |

## RF-08

Decisión autorizante API-01. Justificación y contrato en la [matriz de cierre](matriz-cierre.md). BDD actual en las líneas 289, 297, 303, 319, 336, 348, 362, 601.

### Anterior

> | RF-08 | Selección de archivos | El emisor puede elegir uno o varios archivos regulares legibles, incluyendo archivos vacíos, dentro de los límites de §10. Se muestran nombre y tamaño individual, cantidad y tamaño total; puede retirar elementos antes de encolar. Cancelar el selector no inicia ninguna operación. Archivos inaccesibles, directorios y tamaños excesivos se rechazan con un mensaje; se exige una selección válida antes de continuar. |

### Nuevo

> | RF-08 | Selección de archivos | El emisor puede elegir archivos regulares legibles, incluidos vacíos, dentro de §10. El nombre original se admite en el protocolo hasta 1024 bytes UTF-8 y se conserva en el manifiesto. Se muestran nombre, tamaño individual, cantidad y total; pueden retirarse elementos antes de encolar. Cancelar el selector no inicia una operación. Rechazar fuentes inaccesibles, directorios o entradas fuera de límites con explicación. |

## RF-14

Decisión autorizante API-04/05. Justificación y contrato en la [matriz de cierre](matriz-cierre.md). BDD actual en las líneas 59, 721, 778, 797, 1314, 1350, 1369, 1387, 1395, 1402, 1411, 1428, 1479.

### Anterior

> | RF-14 | Cancelación definitiva | El emisor puede retirar un lote en cola sin contacto remoto si aún no fue autorizado. Cualquiera de las partes puede cancelar definitivamente un lote activo o suspendido. Se invalida la autorización y recuperación restantes, se elimina el temporal no confirmado local y no se inician más archivos. Los ya confirmados se conservan. Si el otro extremo está desconectado, se registra la cancelación local de forma duradera, se le comunica al restablecer contacto y este elimina sus parciales al conocerla o al expirar el plazo. No se garantiza limpieza remota inmediata sin conexión; el extremo que canceló rechaza toda reanudación posterior del lote. |

### Nuevo

> | RF-14 | Cancelación definitiva | El emisor puede retirar un lote en cola sin contacto si no ha enviado oferta. Si la oferta está en tránsito, conserva un terminal local y el receptor puede admitir una barrera anticipada durable, autenticada y acotada, ligada a roles, lote y digest. Cualquiera puede cancelar un lote activo o suspendido. Invalidar autorización y recuperación, limpiar el parcial local y conservar archivos confirmados. Con el otro extremo desconectado o sin evidencia, persistir la cancelación y comunicarla cuando se restablezca contacto autenticado, incluso si una operación conocida involucra un equipo oculto. El otro extremo limpia el parcial al conocerla o al comprobar expiración. No se admite reanudar un lote cancelado ni se afirma limpieza remota sin evidencia. |

## RF-16

Decisión autorizante API-01/03. Justificación y contrato en la [matriz de cierre](matriz-cierre.md). BDD actual en las líneas 455, 472, 484, 492, 521, 533, 541, 569, 578, 593, 601, 615, 625, 634, 664, 1045, 1055, 1063, 1079, 1101, 1395, 1402.

### Anterior

> | RF-16 | Guardado y confirmación | Solo tras verificar y guardar correctamente cada archivo, el receptor confirma su éxito. Un nombre repetido se resuelve mediante un nombre seguro alternativo, sin sobrescribir. El usuario recibe la ubicación final de cada archivo y puede acceder mediante mecanismos del sistema operativo. El lote solo es completado cuando todos sus archivos se confirman. |

### Nuevo

> | RF-16 | Guardado y confirmación | Solo tras verificar y guardar cada archivo se confirma su éxito. El adaptador asigna nombre local seguro cuando proceda y resuelve colisiones sin sobrescribir, conservando el vínculo con el nombre original autenticado. El receptor ve la ubicación final y puede acceder mediante el sistema operativo. Cada extremo declara lote completado con evidencia durable de todos sus archivos, según el resultado conocido localmente. El receptor registra su commit terminal exitoso conforme a RN-18. |

## RF-26

Decisión autorizante API-02/03. Justificación y contrato en la [matriz de cierre](matriz-cierre.md). BDD actual en las líneas 280, 713, 820, 891, 902, 911, 923, 936, 948, 958, 972, 981, 1004, 1013, 1021, 1029, 1038, 1045, 1055, 1063, 1079, 1101, 1119, 1128, 1136, 1168, 1177, 1209, 1224, 1234, 1242, 1250, 1273, 1288, 1300, 1314, 1322, 1334, 1341, 1411, 1464.

### Anterior

> | RF-26 | Reanudación manual segura | Tras pausa, desconexión o cierre, el emisor puede solicitar continuar el mismo lote dentro de su vigencia, incluso después de reiniciar. El receptor puede pedir al emisor que lo reanude, sin iniciar por sí solo el envío de contenido. Al llegar su turno se exige nueva conexión TLS con la misma identidad emparejada, autorización explícita del receptor para continuar el manifiesto original, sesión nueva no reutilizable, fuente original accesible y con tamaño y SHA-256 coincidentes, espacio disponible y validación del checkpoint receptor. Cada extremo comprueba la vigencia de su contexto local. La vigencia indeterminada bloquea la continuación mientras persista. No se reenvían archivos confirmados ni bloques válidos; se continúa desde el offset confirmado por el receptor. Si falta contexto, expira, cambia el original, se pierde confianza o hay corrupción, se bloquea la recuperación y se ofrece un lote nuevo con consentimiento nuevo. Si un permiso de fuente se pierde tras reiniciar, se permite volver a seleccionar el mismo contenido y verificarlo antes de continuar. |

### Nuevo

> | RF-26 | Reanudación manual segura | Tras pausa, desconexión o cierre, E puede continuar el mismo lote dentro de su vigencia, incluso después de reiniciar. R puede pedirlo sin iniciar contenido. Al tomar turno, se requiere nueva conexión TLS con la misma identidad emparejada, manifiesto original, consentimiento explícito nuevo, sesión nueva, espacio y checkpoint válido cuando quede contenido. Cada extremo comprueba su vigencia local y bloquea si es indeterminada. E valida tamaño, SHA-256 y estabilidad de fuentes pendientes o parciales, con reselección idéntica si hace falta. Un recibo durable atribuible obtenido y verificado bajo autorización exime reabrir la fuente de ese archivo, aunque se borre, cambie o se pierda acceso. Continuar desde el offset validado sin reenviar confirmados. Si ya existen todos los recibos, conciliar según RN-18 sin carga ni acceso a originales. Falta de contexto, expiración, fuente pendiente distinta, pérdida de confianza o corrupción bloquean la recuperación. |

## RN-05

Decisión autorizante API-01. Justificación y contrato en la [matriz de cierre](matriz-cierre.md). BDD actual en las líneas 569, 578, 601.

### Anterior

> | RN-05 | La aplicación no acepta rutas remotas como ubicaciones de escritura. El nombre recibido se valida y la ubicación final queda bajo control local. |

### Nuevo

> | RN-05 | El nombre original autenticado se conserva sin normalizarlo para su digest y no autoriza rutas de escritura. El adaptador valida y, cuando procede, asigna un nombre local seguro ligado al elemento. La ruta o referencia privada se mantiene separada y bajo control local. |

## RN-17

Decisión autorizante API-02. Justificación y contrato en la [matriz de cierre](matriz-cierre.md). BDD actual en las líneas 261, 280, 923, 958, 972, 981, 1004, 1013, 1021, 1063, 1350, 1369, 1387, 1402, 1411.

### Anterior

> | RN-17 | Solo se reanuda con el mismo par de identidades confiables, mismo lote y manifiesto, fuente original íntegra, checkpoint válido y nuevo consentimiento receptor. Una cancelación, revocación, expiración o rechazo definitivo invalida el contexto; la ausencia de contacto no equivale a consentimiento. |

### Nuevo

> | RN-17 | Solo se reanuda con el mismo par confiable, lote, manifiesto y consentimiento explícito nuevo. Para datos pendientes se exigen fuente íntegra y checkpoint válido; para archivos con evidencia durable verificada se aplica la exención de RF-26. Cancelación, revocación, expiración o rechazo definitivo invalidan el contexto aplicable. |

## RN-18

Decisión autorizante API-03. Justificación y contrato en la [matriz de cierre](matriz-cierre.md). BDD actual en las líneas 615, 625, 634, 936, 1045, 1055, 1063, 1079, 1101.

### Anterior

> | RN-18 | La confirmación de un archivo guardado debe reconciliarse de forma idempotente: una recuperación nunca duplica archivos confirmados. Los bytes no confirmados pueden reenviarse; los confirmados y validados no. Si el resultado final no puede comprobarse, no se declara éxito ni se reenvía automáticamente. |

### Nuevo

> | RN-18 | La confirmación durable se reconcilia de forma idempotente, sin duplicar archivos ni reenviar bloques confirmados y validados. Tras su commit terminal exitoso, R permite lectura inmediata autorizada hasta 30 s y fija localmente una ventana de solo recibos de 24 h desde el mismo commit. R conserva su éxito y, a falta de evidencia suficiente y recuperación elegible, E queda no confirmado. La reconciliación detallada nueva exige nueva conexión bilateral, sesión, vigencia local en ambos extremos y consentimiento explícito. Cualquiera de los vencimientos aplicables bloquea el efecto; esta ventana no amplía RN-16 ni constituye reanudación efectiva. |

## AC-06

Decisión autorizante API-04/05. Justificación y contrato en la [matriz de cierre](matriz-cierre.md). BDD actual en las líneas 59, 1314, 1350, 1369, 1387, 1395, 1402, 1428.

### Anterior

> | AC-06 | Cancelar definitivamente una operación activa o suspendida; verificar liberación de recursos, invalidación de recuperación y limpieza de parciales. Repetir con el otro extremo desconectado y comprobar rechazo posterior y limpieza remota al contactar o expirar. | RF-14, RF-17, RF-27, RN-17 |

### Nuevo

> | AC-06 | Cancelar con ambos iniciadores, con desconexión y con equipo oculto para una operación conocida. Verificar invalidez, limpieza local, conservación de confirmados y propagación cuando se conoce. Intercalar oferta tardía y barrera durable anticipada, incluido fallo o agotamiento. | RF-14, RF-17, RF-27, RN-17 |

## AC-07

Decisión autorizante API-01. Justificación y contrato en la [matriz de cierre](matriz-cierre.md). BDD actual en las líneas 348, 362, 411, 541, 560, 569, 578, 601, 786, 804.

### Anterior

> | AC-07 | Probar archivos alterados, tamaños incorrectos, nombres inválidos, autorización reutilizada, archivo ajeno al manifiesto y dispositivo ocupado. | RF-11, RF-15–RF-17, RF-24, RNF-08 |

### Nuevo

> | AC-07 | Probar fuentes alteradas, tamaños incorrectos, nombres inseguros y nombres Unicode válidos sobre 255 B hasta 1024 B. Verificar nombre local seguro cuando proceda, rechazo sobre 1024 B, autorización no reutilizable, archivo ajeno y dispositivo ocupado. | RF-08, RF-11, RF-15–RF-17, RF-24, RNF-08 |

## AC-12

Decisión autorizante API-03. Justificación y contrato en la [matriz de cierre](matriz-cierre.md). BDD actual en las líneas 615, 1055, 1079, 1101.

### Anterior

> | AC-12 | Simular pérdida de confirmación final; comprobar estados locales coherentes. | RF-16–RF-19, RN-10 |

### Nuevo

> | AC-12 | Perder confirmación final con receptor terminal. Comparar alcance inmediato, conciliación manual autorizada y ausencia de evidencia o vigencia. Probar límite de la ventana terminal de 24 h e indeterminación. Verificar conservación del resultado receptor, ausencia de nuevos datos y éxito emisor solo cuando se acreditan todos los recibos. | RF-16–RF-19, RF-26, RN-10, RN-18 |

## AC-19

Decisión autorizante API-02. Justificación y contrato en la [matriz de cierre](matriz-cierre.md). BDD actual en las líneas 883, 891, 902, 911, 948, 958, 972, 1063, 1273, 1464.

### Anterior

> | AC-19 | Cerrar y abrir ambas aplicaciones durante un lote autorizado; comprobar recuperación manual desde checkpoint, incluidos cierres entre escritura y confirmación; si la fuente pierde permiso, volver a seleccionar contenido idéntico. | RF-26, RF-27, RNF-10, RNF-14 |

### Nuevo

> | AC-19 | Reiniciar ambos equipos durante un lote autorizado y recuperar desde checkpoint, incluidos cierres entre escritura y confirmación. Reseleccionar fuente pendiente idéntica si perdió permiso. Confirmar que las fuentes ya confirmadas pueden faltar o cambiar sin releerlas ni retransmitirlas. | RF-26, RF-27, RNF-10, RNF-14 |

## FL-04

Decisión autorizante API-05. Justificación y contrato en la [matriz de cierre](matriz-cierre.md). BDD actual en las líneas 832, 849, 863, 1350, 1369, 1428.

### Anterior

> 1. Durante un lote autorizado, cualquiera de las partes puede pausar; una pérdida de conexión, inactividad o cierre se registra como interrupción recuperable si existe contexto válido.
> 2. En pausa o interrupción se cierran conexiones y archivos, se conserva el último checkpoint verificado y persistido, se descartan bytes posteriores no confirmados y se libera el turno. No se inicia otro archivo del lote suspendido.
> 3. Ambos extremos muestran el estado conocido y la vigencia de recuperación. Si no pueden comunicarse, sus estados pueden diferir temporalmente; se reconcilian al volver a contactar.
> 4. Si el usuario cancela definitivamente o se produce un fallo no recuperable, se invalida la recuperación, se limpia el parcial local y se conservan únicamente los archivos ya confirmados. La limpieza remota se ejecuta al recibir la cancelación o al vencer el plazo.
> 5. Una operación suspendida puede continuar mediante FL-08; una terminal no recuperable requiere un lote nuevo y consentimiento nuevo.

### Nuevo

> 1. Durante un lote autorizado, cualquiera de las partes puede pausar; una pérdida de conexión, inactividad o cierre se registra como interrupción recuperable si existe contexto válido.
> 2. En pausa o interrupción se cierran conexiones y archivos, se conserva el último checkpoint verificado y persistido, se descartan bytes posteriores no confirmados y se libera el turno. No se inicia otro archivo del lote suspendido.
> 3. Ambos extremos muestran el estado conocido y la vigencia de recuperación. Si no pueden comunicarse, sus estados pueden diferir temporalmente; se reconcilian al volver a contactar.
> 4. Si el usuario cancela definitivamente o se produce un fallo no recuperable, se invalida la recuperación, se limpia el parcial local y se conservan únicamente los archivos ya confirmados. La limpieza remota se ejecuta al recibir la cancelación o al vencer el plazo.
> 5. Una operación suspendida puede continuar mediante FL-08; un terminal no recuperable requiere un lote nuevo y consentimiento nuevo para otro envío. Si se canceló una oferta en tránsito, arbitrar la barrera y la admisión/aceptación. Con barrera durable previa, rechazar la oferta tardía sin diálogo. Si no se pudo confirmar el registro remoto, conservar la cancelación local e informar el resultado remoto desconocido.

## FL-05

Decisión autorizante API-03. Justificación y contrato en la [matriz de cierre](matriz-cierre.md). BDD actual en las líneas 541, 560, 615, 625, 634, 1045, 1055, 1079, 1101.

### Anterior

> 1. Si el tamaño o hash de un archivo no coincide, el receptor rechaza el temporal, comunica el fallo y detiene el lote; conserva los archivos ya confirmados.
> 2. Si el archivo se verifica y guarda, pero se pierde la confirmación, el receptor conserva su resultado exitoso local y el emisor muestra un resultado no confirmado. El emisor no declara éxito sin confirmación.
> 3. No se reenvía contenido automáticamente ni se continúa con el siguiente archivo si la confirmación se pierde. Si se recupera una operación suspendida, se reconcilian las confirmaciones persistidas del receptor sin duplicar archivos. Cuando no puede determinarse el resultado final, se mantiene el estado no confirmada; no se trata como un archivo parcial reanudable. Una nueva transferencia requiere una nueva autorización.

### Nuevo

> 1. Si el tamaño o hash de un archivo no coincide, el receptor rechaza el temporal, comunica el fallo y detiene el lote; conserva los archivos ya confirmados.
> 2. Si el archivo se verifica y guarda, pero se pierde la confirmación, el receptor conserva su resultado exitoso local y el emisor muestra un resultado no confirmado. El emisor no declara éxito sin confirmación.
> 3. No se reenvía automáticamente ni se inicia el siguiente archivo sin verificar el recibo anterior. Consultar evidencia con alcance inmediato cuando siga vigente. Si se pierde, continuar manualmente conforme a FL-08 y RN-18 dentro de los plazos aplicables. Si la evidencia y la recuperación válidas faltan, mantener no confirmada terminal. Una transferencia nueva requiere autorización nueva.

## FL-08

Decisión autorizante API-02/03. Justificación y contrato en la [matriz de cierre](matriz-cierre.md). BDD actual en las líneas 713, 902, 923, 936, 948, 972, 1004, 1021, 1029, 1038, 1045, 1055, 1063, 1119, 1177, 1273, 1322, 1334.

### Anterior

> 1. Tras una pausa o interrupción, incluido el cierre de una o ambas aplicaciones, el usuario consulta el lote, sus archivos confirmados, el checkpoint disponible y el vencimiento exacto o estimado. Si la vigencia es indeterminada, se informa el motivo del bloqueo y se ofrece cancelar definitivamente.
> 2. El emisor solicita reanudar y encola la continuación al final de la FIFO; si el receptor lo solicita, se requiere acción del emisor. No se inicia una transmisión en segundo plano ni automáticamente al reconectar.
> 3. Al disponer ambos equipos de turno y conexión, se verifica que las identidades emparejadas y el manifiesto original coincidan; el receptor confirma explícitamente la continuación. Se establece una nueva sesión de transferencia autenticada, sin reutilizar permisos de sesión anteriores.
> 4. El emisor comprueba el contenido original mediante tamaño y SHA-256; si perdió acceso, el usuario puede seleccionar de nuevo un archivo idéntico. Cada extremo verifica la vigencia de su contexto local. El receptor valida espacio, prefijo y checkpoint durable contra los hashes esperados. Si hay bytes sin confirmar, se descartan.
> 5. Se continúa el mismo archivo desde el offset validado por el receptor, sin reenviar bloques confirmados ni archivos ya guardados. Se verifica cada bloque restante y, al terminar el archivo, el tamaño y SHA-256 completo antes de publicarlo. Se procesan los archivos pendientes del mismo lote.
> 6. Si el receptor está ocupado o no disponible, se espera una acción manual dentro de la vigencia. Si la vigencia es indeterminada, se bloquea la continuación y se aplica la retención de RN-16. Si rechaza la continuación, el contexto es inválido, se detecta corrupción o vence el plazo, no se transmite contenido; se termina la recuperación y se limpian parciales según corresponda. Si solo se pierde conectividad durante la negociación, el lote sigue recuperable mientras sea válido.

### Nuevo

> 1. Tras una pausa o interrupción, incluido el cierre de una o ambas aplicaciones, el usuario consulta el lote, sus archivos confirmados, el checkpoint disponible y el vencimiento exacto o estimado. Si la vigencia es indeterminada, se informa el motivo del bloqueo y se ofrece cancelar definitivamente.
> 2. El emisor solicita reanudar y encola la continuación al final de la FIFO; si el receptor lo solicita, se requiere acción del emisor. No se inicia una transmisión en segundo plano ni automáticamente al reconectar.
> 3. Al disponer ambos equipos de turno y conexión, se verifica que las identidades emparejadas y el manifiesto original coincidan; el receptor confirma explícitamente la continuación. Se establece una nueva sesión de transferencia autenticada, sin reutilizar permisos de sesión anteriores.
> 4. Tras el consentimiento, E obtiene y verifica los recibos autorizados y determina los archivos pendientes. Para cada fuente pendiente o parcial comprueba acceso, tamaño, SHA-256 y estabilidad; puede reseleccionar contenido idéntico. Para un archivo con recibo durable verificado no abre la fuente. R verifica capacidad y prefijo si queda contenido. Ambos comprueban vigencia local antes del primer efecto.
> 5. Si queda contenido, se continúa desde el offset validado sin reenviar archivos confirmados ni bloques durables validados. Se verifica y publica cada archivo antes de avanzar. Si solo faltaban recibos, se concilian sin reabrir originales, transmitir contenido ni renovar el plazo de RN-16. R conserva su resultado terminal.
> 6. Si el receptor está ocupado o no disponible, se espera una acción manual dentro de la vigencia. Si la vigencia es indeterminada, se bloquea la continuación y se aplica la retención de RN-16. Si rechaza la continuación, el contexto es inválido, se detecta corrupción o vence el plazo, no se transmite contenido; se termina la recuperación y se limpian parciales según corresponda. Si solo se pierde conectividad durante la negociación, el lote sigue recuperable mientras sea válido.
