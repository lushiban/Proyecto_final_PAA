# Cambios normativos autorizados

Conservados 102 identificadores. Para cada ítem se registra la autorización, el contrato, el ST y el BDD actual.

## RF-05

SEC-02 · API §5 · ST-22 · BDD L110, L117, L132, L146, L1504. Justificación y decisión humana en la matriz de cierre.

**Anterior**

> | RF-05 | Conexión manual | Se admite una IPv4 unicast y un puerto válidos dentro del alcance local. Se rechazan entradas inválidas y se informa si el equipo no responde o no es compatible. La conexión no evita el emparejamiento. |

**Nuevo**

> | RF-05 | Conexión manual | Admitir IPv4 unicast y puerto LAN válidos. Informar destino inválido, falta de respuesta observable o incompatibilidad cuando se compruebe. Un TCP alcanzable deja compatibilidad indeterminada hasta el contacto restringido con referencias independientes. Conectar no sustituye el emparejamiento. |
## RF-06

SEC-01/03/06 · API §§3/5.2 · ST-22/24/26 · BDD L110, L155, L202, L232, L240, L761, L1504, L1520. Justificación y decisión humana en la matriz de cierre.

**Anterior**

> | RF-06 | Emparejamiento | Antes del primer intercambio sensible, ambos usuarios confirman la identidad mediante comparación de una huella o un mecanismo equivalente especificado en seguridad. Una identidad no verificada o discrepante impide transferir contenido o metadatos sensibles, incluso al conectar por QR. |

**Nuevo**

> | RF-06 | Emparejamiento | Ambos usuarios comprueban de modo independiente UUID y huella del otro antes del contacto restringido y confirman localmente. TLS verifica posesión bilateral. La confianza persistente se registra por extremo, y un fallo o resultado remoto desconocido no autoriza datos sensibles. Previo al primer intercambio sensible comprobar confianza efectiva bilateral, incluso al conectar por QR. |
## RF-07

SEC-07/08 · API §12.1 · ST-27 · BDD L232, L254, L261, L272, L280, L761, L1520, L1537. Justificación y decisión humana en la matriz de cierre.

**Anterior**

> | RF-07 | Gestión de confianza | Se conserva la identidad verificada del otro equipo. El usuario puede revocar el emparejamiento cuando no exista una transferencia activa con ese equipo; se cancelan los lotes locales pendientes y suspendidos con ese equipo, se invalidan sus permisos de recuperación y se limpian sus parciales locales. Un cambio inesperado de identidad bloquea la recuperación y nuevas operaciones; la nueva identidad no hereda autorizaciones anteriores. |

**Nuevo**

> | RF-07 | Gestión de confianza | Conservar identidad comprobada. La revocación voluntaria solo procede sin operación activa con ese par e invalida de forma durable confianza, lotes pendientes/suspendidos, permisos y parciales atribuibles. La expiración objetiva corta nuevas autorizaciones aun en una conexión abierta, drena efectos admitidos y preserva confirmados. Un cambio de credencial requiere nuevo emparejamiento y no hereda permisos ni recuperación. |
## RF-21

SEC-02 · API §5.1 · ST-22 · BDD L686, L1504. Justificación y decisión humana en la matriz de cierre.

**Anterior**

> | RF-21 | Diagnóstico de conexión | Se muestran dirección local, puerto de escucha, disponibilidad del servicio y último error de red, cuando sean conocidos. El usuario puede comprobar la conectividad de un equipo seleccionado sin iniciar una transferencia de archivos. |

**Nuevo**

> | RF-21 | Diagnóstico de conexión | Mostrar dirección, puerto de escucha, disponibilidad y último error observado cuando se conocen. Una comprobación TCP aislada informa conectividad parcial y compatibilidad indeterminada. Distinguir candidato, contacto compatible y canal confiable disponible, sin iniciar transferencia ni inventar causas de error. |
## RNF-07

SEC-01/05/07 · API §§3/12.1 · ST-22/23/27 · BDD L202, L232, L240, L455, L761, L1493, L1504, L1520, L1537. Justificación y decisión humana en la matriz de cierre.

**Anterior**

> | RNF-07 | Confidencialidad y autenticidad | Las transferencias y sus metadatos sensibles usan TLS con identidad verificada. Se rechaza una identidad no confiable; no se deshabilita la validación para evitar errores. Las claves privadas se protegen y no se incluyen en el repositorio. |

**Nuevo**

> | RNF-07 | Confidencialidad y autenticidad | Usar TLS bilateral con identidad y credencial vigentes antes de metadatos sensibles o archivos. Una conexión existente no prorroga la vigencia. Retirar autorización y salida pendiente al vencer, resolver efectos irreversibles ya admitidos y conservar hechos durables, sin extender RN-16 ni migrar permisos. Proteger claves privadas y excluirlas del repositorio. |
## FL-01

SEC-02/03 · API §5.2 · ST-22/26 · BDD L84, L110, L232, L1504, L1520. Justificación y decisión humana en la matriz de cierre.

**Anterior**

> 1. El usuario abre LocalDrop y configura o conserva el nombre sugerido.
> 2. Habilita la disponibilidad y consulta los dispositivos encontrados.
> 3. Selecciona un dispositivo, introduce su dirección manualmente o lee un QR mostrado por el otro equipo.
> 4. Ambos usuarios verifican la identidad presentada por sus equipos.
> 5. Si la verificación es correcta, se registra el emparejamiento. En caso contrario, se bloquea el intercambio.

**Nuevo**

> 1. El usuario abre LocalDrop y configura o conserva el nombre sugerido.
> 2. Habilita la disponibilidad y consulta los dispositivos encontrados.
> 3. Selecciona un dispositivo, introduce su dirección manualmente o lee un QR mostrado por el otro equipo.
> 4. Ambos usuarios obtienen y comprueban independientemente UUID y huella del otro. Tras el contacto autenticado, confirman localmente y cada extremo registra su propio resultado.
> 5. Con ambas confirmaciones y commits válidos se puede comprobar el canal bilateral de confianza. Una respuesta perdida o commit fallido puede dejar estado asimétrico. Consultar solo el intento atribuible dentro de su ventana original; al perder ese alcance, nueva verificación manual sin intercambio sensible.
## FL-07

SEC-02/04 · API §§5/5.2 · ST-25 · BDD L155, L172, L186, L202, L210, L1504. Justificación y decisión humana en la matriz de cierre.

**Anterior**

> 1. Un equipo visible muestra su QR temporal; el otro lo escanea en Android o importa una imagen QR seleccionada en Android o Windows.
> 2. LocalDrop valida formato, vigencia y destino LAN, comprueba disponibilidad e identidad presentada; si falla, informa y ofrece IP manual.
> 3. Si no existe confianza vigente, ambos usuarios realizan la verificación de identidad y confirman el emparejamiento. Leer el QR no autoriza recibir archivos.

**Nuevo**

> 1. Un equipo visible muestra su QR temporal; el otro lo escanea en Android o importa una imagen QR seleccionada en Android o Windows.
> 2. LocalDrop valida formato y destino LAN. Ambos extremos verifican independientemente UUID y huella antes del contacto restringido. El generador comprueba la vigencia del QR y su vínculo con la identidad y el contacto. Si falla, informar y ofrecer IP manual.
> 3. Si no existe confianza vigente, ambos usuarios confirman localmente el emparejamiento tras comprobar las identidades. La lectura QR no autoriza recibir archivos.
