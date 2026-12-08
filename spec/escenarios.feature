# language: en
# LocalDrop — BDD | Fuente: spec/spec.md v1.3 (aprobada).
# Los escenarios describen resultados esperados, no pruebas ya ejecutadas.
# Etiquetas: HU = historia, RF = requisito funcional, RN = regla de negocio,
# RNF = requisito no funcional, FL = flujo, AC = criterio de aceptación.
# @dos_dispositivos indica comprobación adicional en equipos/entornos adecuados.
# @parametrizable usa tiempos o tamaños candidatos, pendientes de ratificar.
# Usar archivos y equipos sintéticos, LAN controlada y reloj de prueba cuando proceda.
# RNF-11 (mantenibilidad) y RNF-12 (verificabilidad) se comprueban mediante
# revisión de arquitectura, código, trazabilidad y pruebas; no son conductas de usuario.
# Los objetivos de rendimiento y descubrimiento no son garantías para cualquier red.
# La revisión de RNF-07 y RNF-08 también incluye protección de claves, certificados
# y mínimo privilegio; RNF-04 requiere revisión y mediciones de memoria.
# @evidencia_complementaria requiere instrumentación y revisión según evidencias/bdd/reproduccion.md.
# Los contratos técnicos pendientes se consultan en los documentos de diseño.

@LocalDrop
Feature: Intercambio seguro y recuperable de archivos mediante LAN
  Como usuario de LocalDrop
  Quiero enviar y recibir archivos directamente entre dispositivos compatibles
  Para conservar el control, la privacidad y la integridad de mis transferencias

  Rule: Identidad, configuración y visibilidad local

    @HU-01 @RF-01 @RF-02 @RF-20 @RNF-10 @AC-01
    Scenario: Crear y conservar una identidad de instalación
      Given una instalación nueva de LocalDrop
      When el usuario abre la aplicación por primera vez
      Then se genera un identificador de instalación
      When cambia el nombre visible y reinicia la aplicación
      Then se conserva el identificador original
      And se muestra el nuevo nombre

    @HU-01 @RF-01
    Scenario: Conservar la identidad local al cambiar de dirección IP
      Given una instalación con identificador conocido y una dirección IPv4 de prueba
      When el mismo equipo obtiene otra dirección IPv4 en la LAN
      Then LocalDrop conserva el identificador original de la instalación
      And el identificador se conserva después de reiniciar LocalDrop

    @HU-11 @RF-02 @RF-20 @RF-23 @RNF-10 @AC-01 @AC-15
    Scenario: Desactivar la visibilidad
      Given un equipo visible con un QR vigente
      When el usuario desactiva su disponibilidad
      Then el equipo deja de anunciarse y de aceptar nuevas solicitudes
      And no puede emitir nuevos QR
      And el QR anterior queda invalidado
      When se reinicia la aplicación
      Then se conserva la disponibilidad desactivada

    @HU-11 @RF-02
    Scenario: Desactivar visibilidad durante una transferencia activa
      Given un lote autorizado en transmisión
      When el receptor desactiva su disponibilidad
      Then la operación activa continúa y no se cancela al desactivar la disponibilidad
      And no se aceptan nuevas solicitudes

    @RF-02 @RF-14 @RN-13 @AC-06
    Scenario Outline: Comunicar una cancelación conocida con el equipo oculto del lado <equipo>
      Given dos pares con identidad bilateral vigente y un lote suspendido que ambos conocen
      And el <equipo> está oculto
      When un extremo comunica al otro su cancelación definitiva autenticada del lote
      Then la identidad, los roles y el manifiesto original permiten conocer la cancelación
      And el otro limpia su parcial propio al conocerla y conserva los archivos confirmados
      And el equipo oculto continúa bloqueando ofertas, emparejamientos y continuaciones nuevas
      And el equipo oculto no reanuda anuncios ni habilita contacto público

      Examples:
        | equipo                    |
        | iniciador de la cancelación |
        | receptor de la cancelación  |

    @HU-11 @RF-20 @RNF-10 @AC-08
    Scenario: Conservar preferencias de recepción y gestionar un destino inaccesible
      Given una ubicación de recepción seleccionada por el usuario
      When reinicia LocalDrop
      Then se conserva la preferencia
      When la ubicación deja de estar disponible y llega una solicitud
      Then se solicita una ubicación alternativa antes de recibir contenido

  Rule: Descubrimiento automático y conexión manual

    @HU-02 @RF-03 @RN-01 @RN-11 @RNF-05 @FL-01 @AC-02 @parametrizable @dos_dispositivos
    Scenario: Descubrir un equipo visible sin duplicados
      Given dos equipos visibles en una LAN de prueba compatible y sin entradas previas del equipo remoto
      And la prueba registra los anuncios UDP y el instante en que el equipo remoto comienza a anunciarse
      When el observador local recibe anuncios UDP repetidos sin introducir una dirección manualmente
      Then aparece el equipo dentro del objetivo de detección configurado para el ensayo
      And se registra el tiempo transcurrido y las condiciones de la LAN en cada ejecución
      And muestra una sola entrada con nombre, plataforma, dirección y estado de confianza
      And excluye al propio equipo y no presenta al remoto como autenticado por el solo anuncio
      And los anuncios observados no contienen nombres de archivos, contenido, tokens ni secretos

    @HU-02 @RF-03
    Scenario: Distinguir equipos con el mismo nombre
      Given dos equipos remotos con igual nombre visible e identidades distintas
      When ambos son descubiertos
      Then se presentan como equipos distintos con sus datos de conexión

    @HU-02 @RF-04 @RNF-05 @AC-02 @parametrizable
    Scenario: Expirar la disponibilidad de un equipo
      Given un equipo disponible y el instante de recepción de su último anuncio UDP
      When el reloj de prueba avanza hasta justo antes del plazo de expiración configurado sin nuevos anuncios
      Then el equipo sigue disponible
      When el reloj alcanza ese plazo sin recibir otro anuncio
      Then el equipo se marca no disponible o se retira de la lista
      And la dirección obsoleta no se presenta como conexión verificada

    @HU-03 @RF-05 @RF-06 @RN-01 @FL-01 @AC-02
    Scenario: Conectar manualmente a un equipo compatible
      Given un equipo compatible alcanzable por IPv4 local y puerto
      When el usuario introduce la dirección y el puerto válidos
      Then puede establecer contacto con ese equipo
      And se exige el emparejamiento si su identidad no está verificada

    @HU-03 @RF-05 @RNF-08
    Scenario Outline: Rechazar datos de conexión inválidos — <direccion> / <puerto>
      Given la vista de conexión manual
      When el usuario introduce la dirección "<direccion>" y el puerto "<puerto>"
      Then la entrada se rechaza con una explicación
      And no se inicia una transferencia

      Examples:
        | direccion       | puerto |
        | 999.1.1.1       | 45454  |
        | 224.0.0.1       | 45454  |
        | 255.255.255.255 | 45454  |
        | 192.168.1.10    | 0      |
        | 192.168.1.10    | 65536  |

    @HU-03 @RF-05 @RNF-06 @AC-02 @parametrizable
    Scenario Outline: Informar de un destino no utilizable — <condicion>
      Given una dirección local de formato válido
      And el destino se encuentra en la condición "<condicion>"
      When el usuario intenta conectar
      Then se informa del problema sin iniciar una transferencia
      And no se presenta la conexión como verificada

      Examples:
        | condicion                     |
        | no responde                   |
        | protocolo incompatible        |
        | aislamiento de clientes LAN   |

    @HU-02 @HU-03 @RF-03 @RF-05 @RF-23
    Scenario: Mostrar alternativas cuando no hay equipos descubiertos
      Given una LAN sin anuncios de equipos compatibles disponibles
      When el usuario consulta los dispositivos
      Then se muestra un estado vacío comprensible
      And se ofrecen conexión manual y lectura de QR

  Rule: Descubrimiento asistido mediante QR

    @HU-03 @RF-06 @RF-23 @RN-01 @RN-14 @RNF-06 @FL-07 @AC-02 @AC-15 @dos_dispositivos
    Scenario Outline: Generar y leer un QR vigente en las plataformas objetivo — <emisorQR> / <lectorQR> / <metodo>
      Given un equipo visible con LocalDrop en "<emisorQR>"
      And otro equipo con LocalDrop en "<lectorQR>" que todavía no está emparejado con el primero
      When el primero genera y muestra un QR
      And el segundo lo lee mediante "<metodo>" con el reloj de prueba inmediatamente antes de los 120 segundos
      Then el lector verifica la versión compatible, la dirección de alcance local, el puerto, el identificador y la huella de identidad pública
      And comprueba que el destino responde y presenta la identidad anunciada
      And el equipo que generó el QR comprueba que sigue vigente
      And el contacto sigue sin conceder confianza hasta la verificación bilateral ni permiso para transferir archivos

      Examples:
        | emisorQR | lectorQR | metodo              |
        | Windows  | Android  | cámara              |
        | Windows  | Android  | imagen seleccionada |
        | Android  | Windows  | imagen seleccionada |

    @HU-03 @RF-23 @RN-14 @RNF-06 @FL-07 @AC-15
    Scenario Outline: Rechazar un QR a los <edad> segundos aunque el lector lo considere válido
      Given un QR cuya antigüedad según el reloj de su generador es de <edad> segundos
      And el lector presenta una vigencia que considera válida
      When se intenta establecer contacto usando ese QR
      Then el generador del QR rechaza su utilización por vencimiento
      And no se concede confianza ni permiso de transferencia
      And se ofrece conexión manual

      Examples:
        | edad |
        | 120  |
        | 121  |

    @HU-03 @RF-23 @RN-14 @RNF-08 @FL-07 @AC-15
    Scenario Outline: Rechazar un QR inadecuado — <condicion>
      Given una imagen o código QR con la condición "<condicion>"
      When el usuario intenta leerlo desde LocalDrop
      Then se informa del fallo
      And no se abre un enlace ni se conecta a un destino arbitrario
      And se ofrece conexión manual

      Examples:
        | condicion                    |
        | ilegible                     |
        | formato incompatible         |
        | destino fuera de la LAN      |
        | contenido de enlace externo  |
        | QR invalidado por visibilidad |

    @HU-03 @HU-04 @RF-06 @RF-23 @RN-14 @RNF-07 @FL-07 @AC-15
    Scenario: Bloquear un QR con huella discrepante
      Given un QR vigente que anuncia una huella de identidad
      And el equipo contactado presenta una identidad distinta
      When se verifica la identidad del destino
      Then se bloquea el emparejamiento y la transferencia
      And no se intercambian metadatos sensibles ni contenido

    @HU-03 @RF-23 @FL-07 @AC-15
    Scenario: Ofrecer conexión manual cuando el destino de un QR válido no responde
      Given un QR vigente con campos válidos y dirección de alcance local
      And el equipo contactado no responde
      When el usuario intenta conectar leyendo el QR
      Then se informa que el destino no responde y se ofrece conexión manual
      And el destino no se presenta como verificado ni se inicia una transferencia

    @HU-03 @RF-23 @AC-15
    Scenario Outline: Conectar sin depender de una cámara — <condicion>
      Given un equipo con la condición "<condicion>"
      When el usuario abre la opción de conexión mediante QR
      Then puede elegir una imagen QR
      And puede optar por conexión manual

      Examples:
        | condicion                     |
        | Android sin permiso de cámara |
        | Windows sin cámara web        |

  Rule: Emparejamiento, identidad criptográfica y confianza

    @HU-04 @RF-06 @RF-07 @RN-01 @RN-02 @RNF-07 @FL-01 @AC-03
    Scenario: Emparejar bilateralmente dos equipos
      Given dos dispositivos compatibles todavía no emparejados
      When ambos usuarios verifican y confirman las identidades presentadas
      Then cada equipo conserva la identidad verificada del otro
      And se habilita solicitar transferencias mediante un canal TLS autenticado
      And el emparejamiento por sí solo no autoriza recibir un lote

    @HU-04 @RF-06 @RF-09 @RN-01 @RNF-07 @AC-03
    Scenario Outline: Impedir intercambio sensible sin identidad verificada — <condicion>
      Given un contacto con la condición "<condicion>"
      When se intenta solicitar una transferencia
      Then se bloquea el envío de metadatos sensibles y contenido
      And se informa de la falta de confianza o verificación

      Examples:
        | condicion                            |
        | identidad no confirmada por una parte |
        | huella discrepante                   |
        | identidad criptográfica inesperada   |
        | certificado no vinculado a la identidad verificada |

    @HU-04 @RF-07 @RF-20
    Scenario: Conservar confianza al cambiar la dirección IP
      Given un equipo emparejado cuya identidad criptográfica no ha cambiado
      When se descubre con una dirección IP distinta y se verifica su identidad
      Then se actualizan sus datos de conexión
      And se conserva el emparejamiento

    @HU-04 @HU-11 @RF-07 @RN-17 @AC-03
    Scenario: Revocar la confianza de un equipo sin operación activa con él
      Given un equipo emparejado con lotes locales pendientes y suspendidos
      And no hay una operación activa con ese equipo
      When el usuario revoca el emparejamiento
      Then la identidad deja de ser confiable
      And se cancelan los lotes locales pendientes y suspendidos con ese equipo
      And se invalidan sus permisos de recuperación y se limpian sus parciales locales
      And se conservan los archivos ya confirmados
      And un nuevo intercambio requiere verificar nuevamente la identidad

    @HU-11 @RF-07
    Scenario: Impedir revocar la confianza durante una operación con ese equipo
      Given una transferencia activa con un equipo cuya identidad fue verificada
      When el usuario intenta revocar el emparejamiento con ese equipo
      Then la revocación no se efectúa y la identidad sigue siendo confiable
      When la operación termina y el usuario vuelve a solicitar la revocación
      Then el emparejamiento con ese equipo queda revocado

    @HU-04 @RF-07 @RF-26 @RN-17 @AC-03 @AC-20
    Scenario: Bloquear nuevas operaciones y recuperación si cambia la identidad
      Given un equipo conocido con un lote suspendido recuperable
      When el equipo presenta una identidad criptográfica inesperada
      Then se bloquean la recuperación y las nuevas transferencias
      And la nueva identidad no hereda las autorizaciones anteriores

  Rule: Selección de archivos y límites del lote

    @HU-05 @RF-08 @RF-09 @FL-02
    Scenario: Seleccionar y revisar varios archivos
      Given un destinatario emparejado y tres archivos sintéticos legibles
      When el emisor selecciona los tres archivos y retira uno antes de encolar
      Then se muestran los dos archivos restantes y sus tamaños individuales
      And se muestran la cantidad y el tamaño total correctos
      And puede encolar el lote con esos dos archivos

    @HU-05 @RF-08
    Scenario: Cancelar el selector sin iniciar una operación
      Given el selector de archivos abierto sin una selección válida previa
      When el usuario cancela el selector
      Then no se crea ni se encola ningún lote

    @HU-05 @RF-08 @RNF-03 @AC-11
    Scenario Outline: Validar el límite individual inclusivo — <bytes>
      Given un archivo sintético regular y legible de "<bytes>" bytes
      When el usuario selecciona el archivo en un lote vacío
      Then el resultado de validación es "<resultado>"

      Examples:
        | bytes     | resultado |
        | 0         | admitido  |
        | 1         | admitido  |
        | 1048576   | admitido  |
        | 10485760  | admitido  |
        | 104857600 | admitido  |
        | 524288000 | admitido  |
        | 524288001 | rechazado |

    @HU-05 @RF-08 @RNF-03 @AC-11
    Scenario Outline: Validar cantidad y tamaño agregado del lote — <cantidad> / <bytes>
      Given una selección de "<cantidad>" archivos sintéticos regulares dentro del límite individual
      And su tamaño agregado es "<bytes>" bytes
      When se valida la selección antes de encolar
      Then el resultado de validación es "<resultado>"
      And si se rechaza se explica el límite incumplido y no se encola

      Examples:
        | cantidad | bytes      | resultado |
        | 10       | 10485760   | admitido  |
        | 3        | 1073741824 | admitido  |
        | 10       | 1073741824 | admitido  |
        | 11       | 11         | rechazado |
        | 3        | 1073741825 | rechazado |
        | 0        | 0          | rechazado |

    @HU-05 @RF-08 @RNF-08
    Scenario Outline: Rechazar fuentes no admitidas — <fuente>
      Given una selección que contiene "<fuente>"
      When el emisor intenta encolar el lote
      Then se informa de la fuente inválida
      And no se encola esa selección inválida

      Examples:
        | fuente                  |
        | un directorio completo  |
        | un archivo inaccesible  |

    @HU-05 @RF-08 @RF-09 @RN-09 @FL-02 @AC-07
    Scenario Outline: Revalidar fuentes cuando llega el turno del lote — <cambio>
      Given un lote pendiente que todavía no ha sido autorizado
      And una de sus fuentes "<cambio>" durante la espera
      When llega el turno del lote
      Then no se solicita ni envía silenciosamente el contenido alterado o inaccesible
      And se exige revisión del lote o nueva selección

      Examples:
        | cambio                 |
        | desaparece             |
        | cambia de contenido    |
        | pierde permiso de lectura |

    @HU-05 @RF-08 @RF-09 @RN-09 @FL-02 @AC-07
    Scenario: Exigir revisión si una fuente cambia durante la preparación
      Given un lote activo en preparación para el que ya se obtuvo el manifiesto y todavía no se ha solicitado autorización
      When cambia el contenido de una fuente antes de solicitar el envío
      Then se exige revisar el lote o seleccionar de nuevo el archivo
      And no se solicita ni se transmite silenciosamente el lote con la fuente alterada

  Rule: Autorización explícita de cada lote

    @HU-06 @RF-09 @RF-10 @RF-11 @RN-02 @RN-03 @FL-02 @AC-14
    Scenario: Autorizar el manifiesto completo de un lote
      Given un emisor y un receptor emparejados con capacidad disponible
      And el receptor ha recibido por el canal autenticado el manifiesto necesario de tres archivos
      When el receptor consulta la solicitud antes de decidir
      Then solo puede aceptar o rechazar el lote completo y no recibe contenido todavía
      When el receptor acepta
      Then se autoriza exclusivamente ese lote y su manifiesto
      And el emisor recibe la decisión si sigue conectado

    @HU-06 @RF-09 @RF-11 @RF-17 @FL-03 @AC-05
    Scenario: Rechazar una solicitud inicial
      Given una solicitud de lote pendiente de decisión
      When el receptor rechaza el lote
      Then se registra el estado rechazada
      And no se transmite contenido ni se concede recuperación
      And se libera el turno

    @HU-06 @RF-11 @RF-17 @RNF-06 @FL-03 @AC-05 @parametrizable
    Scenario: Expirar una solicitud sin respuesta
      Given una solicitud pendiente de decisión y su plazo definido
      When vence ese plazo sin aceptación
      Then se registra el estado expirada
      And no se transmite contenido ni se concede recuperación
      And se libera el turno

    @HU-06 @RF-10 @RF-17 @RNF-03
    Scenario Outline: No autorizar un lote que el receptor no puede guardar — <recurso>
      Given una solicitud válida para un receptor emparejado
      And el receptor carece de "<recurso>"
      When se comprueba si puede aceptar el lote
      Then no se autoriza la recepción
      And se informa del problema sin transmitir contenido

      Examples:
        | recurso                  |
        | espacio suficiente       |
        | permisos de escritura    |
        | capacidad de recuperación reservable |

    @HU-06 @RF-11 @RN-02 @RN-03 @RNF-08 @AC-07 @AC-20
    Scenario Outline: Impedir la reutilización o modificación de una autorización — <accion>
      Given un lote autorizado para un emisor y receptor específicos
      When se intenta "<accion>" sin consentimiento nuevo válido
      Then se rechaza la operación no autorizada
      And no se publican archivos ajenos al manifiesto original
      And no se duplican archivos ya confirmados

      Examples:
        | accion                               |
        | añadir un archivo al manifiesto       |
        | sustituir un archivo autorizado      |
        | iniciar el mismo lote dos veces       |
        | usar un permiso de sesión anterior    |
        | enviar desde otra identidad           |
        | enviar a otro destinatario           |

    @RF-11 @RF-17 @RN-03
    Scenario: Perder la conexión antes de la aceptación
      Given un lote cuya solicitud todavía no ha sido autorizada
      When se pierde la conexión o se cierra la aplicación
      Then no se transmite contenido
      And no se conserva un permiso de recuperación autorizado
      And un nuevo envío requiere una solicitud nueva

    @HU-06 @RF-10 @RF-11 @RNF-09
    Scenario: Presentar una solicitud entrante durante la navegación
      Given el receptor disponible y emparejado está usando LocalDrop en primer plano
      And está consultando una vista distinta de recepción
      When llega una solicitud válida de transferencia
      Then puede consultar la identidad del emisor, los nombres y tamaños individuales, la cantidad y el tamaño total del lote
      And puede aceptar o rechazar explícitamente la solicitud

    @RF-11 @RF-12 @RF-17 @RNF-06 @parametrizable
    Scenario: No iniciar contenido con una autorización inicial vencida
      Given un lote aceptado cuyo permiso temporal de inicio sigue vigente
      And todavía no se ha iniciado el primer archivo
      When vence el plazo definido para iniciar la transferencia
      Then no se permite iniciar contenido con ese permiso vencido
      And se informa del estado conforme a la vigencia del contexto
      And no se reutiliza el permiso de sesión anterior

  Rule: Transferencia principal, integridad y confirmación

    @HU-08 @RF-12 @RF-15 @RF-16 @RF-18 @RN-07 @RNF-01 @RNF-07 @FL-02 @AC-04 @dos_dispositivos
    Scenario Outline: Completar un lote de archivos entre Android y Windows — <origen> / <destino>
      Given un emisor en "<origen>" y un receptor en "<destino>" emparejados
      And un lote autorizado de varios archivos sintéticos con tamaños y SHA-256 conocidos
      When se transmiten los archivos en secuencia mediante el canal TLS autenticado
      Then cada archivo se verifica y se guarda correctamente antes de confirmarse
      And no se inicia el siguiente archivo antes de confirmar el anterior
      And el tamaño y SHA-256 de cada archivo guardado coinciden con el original
      And el receptor muestra cómo acceder a los archivos
      And el emisor registra el lote completado tras recibir todas las confirmaciones
      And se libera el turno y se actualizan ambos historiales

      Examples:
        | origen  | destino |
        | Android | Windows |
        | Windows | Android |

    @RF-12 @RF-15 @RF-16 @FL-02 @dos_dispositivos @condicionado
    Scenario Outline: Comprobar interoperabilidad en equipos de la misma plataforma si están disponibles — <plataforma>
      Given dos equipos de "<plataforma>" disponibles para la comprobación
      And ambos utilizan la misma versión compatible del protocolo y están emparejados
      When el receptor autoriza un lote sintético y se transmite
      Then se comprueba su recepción e integridad mediante el mismo protocolo

      Examples:
        | plataforma |
        | Android    |
        | Windows    |

    @RF-11 @RF-12 @RF-15 @RF-16 @RN-12 @RNF-02 @FL-02 @AC-10 @dos_dispositivos
    Scenario: Transferir archivos sin acceso a Internet
      Given dos equipos instalados y configurados con conectividad LAN disponible
      And el acceso a Internet está deshabilitado
      When se emparejan si es necesario y se autoriza y transmite un lote válido
      Then los archivos se reciben y verifican correctamente
      And no se contacta a servicios externos para efectuar la transferencia

    @HU-08 @RF-12 @RF-15 @RF-16 @RNF-03 @AC-11
    Scenario Outline: Transferir archivos válidos de diferentes tamaños — <bytes>
      Given un lote autorizado con un archivo sintético de "<bytes>" bytes y SHA-256 conocido
      When se transmite mediante lectura y escritura progresivas
      Then el archivo recibido tiene el tamaño y hash esperados
      And se confirma el archivo tras guardarlo

      Examples:
        | bytes     |
        | 0         |
        | 1048576   |
        | 10485760  |
        | 104857600 |
        | 524288000 |

    @RF-12 @RNF-04 @AC-11 @evidencia_complementaria
    Scenario Outline: Procesar por streams un archivo sintético de <tamaño> MiB
      Given un lote autorizado con un archivo sintético de <tamaño> MiB y un observador de lectura, escritura y memoria
      When se completa la transferencia y se registra el progreso de lectura y escritura durante el envío y la recepción
      Then se observan lecturas y escrituras sucesivas antes de completar el archivo
      And la revisión del código y las mediciones del ensayo permiten comprobar que los buffers son acotados sin cargar un archivo completo en memoria
      And se conserva la evidencia con el tamaño, las condiciones de ejecución y el consumo observado

      Examples:
        | tamaño |
        | 10     |
        | 100    |
        | 500    |

    @RF-12 @RF-15 @RF-16 @RNF-03 @AC-11
    Scenario Outline: Transferir lotes válidos en los límites agregados — <cantidad> / <bytes>
      Given un lote autorizado con "<cantidad>" archivos sintéticos de tamaño individual permitido
      And el tamaño total es "<bytes>" bytes
      When se transmiten y confirman todos en secuencia
      Then el lote se completa con todos los archivos íntegros

      Examples:
        | cantidad | bytes      |
        | 10       | 10485760   |
        | 3        | 1073741824 |

    @HU-08 @RF-12 @RF-15 @RF-16 @RN-07 @RN-08
    Scenario: No publicar el archivo antes de verificarlo y guardarlo
      Given un archivo autorizado que todavía se está recibiendo
      When llega su contenido parcial o se alcanza el total de bytes sin verificar
      Then el contenido permanece en un temporal privado
      And no se presenta como archivo recibido válido
      And el lote no se declara completado

    @HU-08 @RF-15 @RF-16 @RF-17 @RN-13 @FL-05 @AC-07 @AC-14
    Scenario Outline: Detener el lote ante un fallo no recuperable en su segundo archivo — <fallo>
      Given un lote autorizado de tres archivos
      And el primer archivo está guardado y confirmado
      When el segundo presenta "<fallo>"
      Then el segundo se marca fallido y no se publica como válido
      And se limpia su temporal inválido y no se inicia el tercero
      And se conserva el primer archivo sin revertirlo
      And se informa del resultado parcial y su motivo
      And no se ofrece recuperar ese contexto inválido

      Examples:
        | fallo                         |
        | hash SHA-256 final incorrecto |
        | tamaño distinto del autorizado |
        | hash de bloque incorrecto     |
        | error de guardado no recuperable |
        | pérdida de espacio sin recuperación válida |

    @RF-12 @RF-15 @RF-17 @RN-09 @RN-13 @FL-05 @AC-07
    Scenario: Impedir confirmar contenido alterado durante la transmisión
      Given un lote de tres archivos con el primero guardado y confirmado
      And el segundo se está enviando con tamaño y SHA-256 del manifiesto autorizado
      When la fuente del segundo cambia de modo que los bytes recibidos no coinciden con el manifiesto
      Then no se confirma ni publica el segundo como válido y se informa el fallo de integridad
      And se limpia su temporal inválido y no empieza el tercero
      And se conserva el primer archivo confirmado

    @HU-08 @RF-16 @RN-05 @RN-06 @RNF-08 @AC-07
    Scenario: Guardar un archivo sin sobrescribir otro con el mismo nombre
      Given un archivo existente en el destino de recepción
      And un nuevo archivo autorizado con el mismo nombre
      When el nuevo archivo se recibe y verifica
      Then se guarda con un nombre seguro alternativo
      And el contenido del archivo existente permanece intacto
      And no se ejecuta automáticamente el archivo recibido

    @HU-08 @RF-16 @RN-05 @RN-06 @RNF-08 @AC-07
    Scenario Outline: Impedir que el nombre remoto controle la ruta de escritura — <nombre>
      Given un manifiesto que contiene un nombre de archivo "<nombre>"
      When el receptor valida el nombre y la ubicación de recepción
      Then el nombre se rechaza o normaliza de forma segura
      And no se escribe fuera del destino local autorizado
      And no se sobrescribe ningún archivo existente

      Examples:
        | nombre                |
        | ../fuera.txt          |
        | carpeta/archivo.txt   |
        | C:/fuera.txt          |
        | CON                   |

    @HU-08 @RF-15 @RF-16
    Scenario: Recibir un nombre Unicode válido
      Given un archivo sintético llamado "investigación-ñ.txt"
      And el nombre es admitido por el destino local
      When se autoriza, recibe, verifica y guarda el archivo
      Then su contenido es íntegro
      And se conserva el nombre seguro cuando la plataforma lo permite

    @RF-08 @RF-16 @RN-05 @RN-06 @RNF-08 @AC-07
    Scenario Outline: Recibir nombres Unicode largos con destino seguro — <caso>
      Given un archivo regular con nombre original de <bytes> bytes UTF-8, sin sintaxis de ruta
      And el destino necesita un nombre local alternativo seguro
      When se revisa el lote para transferirlo
      Then <resultado>
      And ningún archivo existente se sobrescribe

      Examples:
        | caso                             | bytes | resultado                                                              |
        | 130 letras á seguidas de .txt     | 264   | se conserva el original autenticado y se asigna un nombre local seguro |
        | límite inclusivo Unicode         | 1024  | se acepta con destino seguro sin normalizar el original                |
        | un byte sobre el límite          | 1025  | se rechaza la entrada con explicación antes de autorizar                |

    @HU-08 @HU-09 @RF-16 @RF-17 @RF-18 @RN-10 @RN-18 @FL-05 @AC-12
    Scenario: Perder la confirmación final sin contexto que permita reconciliarla
      Given un archivo recibido, verificado y guardado por el receptor
      And el emisor no dispone de una recuperación válida para comprobar su resultado final
      When se pierde la confirmación de recepción
      Then el receptor conserva su archivo y resultado exitoso local
      And el emisor registra un resultado no confirmado, no éxito
      And no se reenvía contenido automáticamente ni se duplica el archivo
      And una nueva transferencia requiere nueva autorización

    @HU-08 @RF-12 @RF-16 @RF-18 @RN-10 @RN-18 @FL-05
    Scenario: Detener el avance si se pierde la confirmación del primer archivo
      Given un lote autorizado de tres archivos que se envían en secuencia
      And el receptor acaba de verificar y guardar el primero con confirmación persistida
      When se pierde esa confirmación antes de que la reciba el emisor
      Then el emisor muestra el primer resultado como no confirmado y no declara éxito del lote
      And no inicia el segundo archivo ni reenvía el primero automáticamente
      And el receptor conserva un solo ejemplar del primer archivo y su resultado exitoso local

    @HU-09 @RF-16 @RF-17 @RF-18 @RF-19 @RN-10 @RN-18 @FL-05
    Scenario: Mantener no confirmado el lote si no se puede aclarar su primera confirmación
      Given un lote con archivos pendientes cuya primera confirmación se perdió
      And el receptor conserva verificado y guardado el primer archivo
      When se determina que el emisor no dispone de una recuperación válida para aclarar la confirmación
      Then el emisor conserva el resultado no confirmado sin declarar éxito ni ofrecer un parcial reanudable
      And no inicia ningún archivo pendiente ni reenvía el primero automáticamente
      And el receptor conserva su resultado local y el único ejemplar que guardó

  Rule: Progreso, diagnóstico y experiencia de usuario

    @HU-07 @RF-13 @RNF-09 @AC-09
    Scenario: Mostrar progreso global ponderado por bytes
      Given un lote con dos archivos de 100 MiB y 300 MiB
      And el primero está confirmado y se han procesado 100 MiB del segundo
      When se consulta la transferencia activa
      Then se muestra un progreso global del 50 por ciento
      And se muestra un archivo confirmado de dos y el estado del archivo actual
      And se muestran velocidad y tiempo restante solo si hay datos suficientes
      And el 100 por ciento de bytes no se interpreta por sí solo como éxito

    @HU-07 @RF-13 @AC-14
    Scenario: Mostrar progreso de un lote de archivos vacíos
      Given un lote autorizado de dos archivos de 0 bytes
      And se ha confirmado correctamente el primero
      When el usuario consulta el progreso
      Then se muestra un progreso del 50 por ciento basado en archivos confirmados
      When se confirma correctamente el segundo
      Then se muestra el lote completado sin división por cero

    @HU-08 @RF-10 @RF-11 @RF-12 @RF-13 @RF-15 @RF-16 @RN-07 @AC-14
    Scenario: Autorizar y completar un lote de dos archivos vacíos
      Given dos archivos sintéticos distintos de 0 bytes con SHA-256 esperado conocido y un destinatario emparejado
      When el receptor acepta el lote completo y se realiza el envío
      Then se verifica el tamaño y SHA-256 del contenido vacío de cada archivo antes de guardarlo y confirmarlo
      And el receptor conserva un archivo independiente por cada elemento autorizado
      And el progreso se calcula por archivos confirmados y el lote se completa solo al confirmar ambos

    @HU-07 @RF-13 @RF-22 @RNF-09 @AC-09
    Scenario Outline: No mostrar velocidad o tiempo restante ficticios — <estado>
      Given un lote en estado "<estado>"
      When el usuario consulta sus métricas
      Then no se muestra una velocidad de transmisión activa ficticia
      And no se muestra un tiempo restante inventado
      And el estado se comunica de forma comprensible sin depender solo del color

      Examples:
        | estado        |
        | en cola       |
        | pausada       |
        | interrumpida  |

    @HU-12 @RF-21 @AC-09
    Scenario: Consultar diagnóstico sin transferir archivos
      Given un equipo local y un destino seleccionado
      When el usuario comprueba su conectividad
      Then se informa del resultado y del último error conocido si existe
      And se muestran dirección local, puerto de escucha y disponibilidad del servicio cuando se conocen
      And no se inicia una transferencia de archivos
      And las mediciones no disponibles se indican como tales

    @HU-12 @RF-18 @RF-22 @AC-09
    Scenario: Distinguir métricas medidas y tiempos de espera
      Given un lote que ha pasado por cola, transmisión y suspensión
      When el usuario consulta su historial de métricas
      Then se distinguen los tiempos de cola, transmisión y suspensión cuando son medibles
      And se distinguen bytes únicos confirmados y bytes reenviados cuando son medibles
      And se indica tamaño, duración, velocidad promedio y resultado de integridad cuando corresponden
      And no se inventan mediciones ni se presenta el tiempo restante como garantía

    @HU-12 @RF-18 @RF-22 @AC-09
    Scenario: Mostrar métricas de una transferencia con bytes y tiempos conocidos
      Given un lote de un archivo de 1048576 bytes con 3 segundos en cola y 2 segundos de suspensión según un reloj de prueba
      And se transmiten los 1048576 bytes en 4 segundos activos sin reenviar bytes y se verifica su integridad
      When el usuario consulta el detalle del archivo y del lote
      Then se muestran 1048576 bytes, 4 segundos de transmisión y un resultado de integridad correcto
      And la velocidad promedio corresponde a 262144 bytes por segundo o su equivalente con unidad explícita
      And se distinguen los 3 segundos en cola, los 2 segundos de suspensión, los bytes únicos confirmados y los cero bytes reenviados

    @HU-07 @RF-13 @RF-26 @RF-27 @RN-15 @FL-08
    Scenario: Reajustar el progreso al prefijo validado por el receptor
      Given un lote de un archivo de 8 MiB que antes de suspenderse mostraba 3 MiB procesados
      And el receptor conserva un checkpoint válido de 2 MiB con 1 MiB adicional sin confirmar
      When se valida el checkpoint al continuar manualmente antes de transmitir más bytes
      Then se descarta el exceso sin confirmar
      And el progreso del lote refleja 2 MiB y 25 por ciento antes de que se transmitan más bytes

    @HU-07 @RF-14 @RF-25 @RNF-09
    Scenario: Mantener la interfaz operable durante las tareas de red
      Given una transferencia activa de un archivo sintético grande
      When el usuario consulta las vistas de la aplicación y sus controles de transferencia
      Then puede consultar el estado y utilizar los controles aplicables
      And pausar y cancelar definitivamente se presentan como acciones distintas
      And los estados y errores no se comunican solo mediante colores

  Rule: Cola FIFO y exclusión de operaciones

    @HU-05 @RF-09 @RF-24 @RN-04 @FL-06 @AC-13
    Scenario: Procesar lotes según orden FIFO sin solapamiento
      Given un equipo con una operación activa y tres lotes salientes A, B y C en ese orden
      When se libera el turno de la operación activa
      Then se prepara el lote A y no se envían solicitudes para B o C
      When A termina y libera el turno
      Then se prepara B antes de C
      When B termina y libera el turno
      Then se prepara C
      And nunca hay más de una operación activa por dispositivo

    @HU-05 @RF-09 @RF-24 @RNF-06 @FL-06 @parametrizable
    Scenario: Esperar el turno sin conexión, permiso ni plazos de solicitud
      Given una operación activa y un lote ordinario válido esperando detrás de ella
      When el reloj de prueba avanza en cola más que el plazo de decisión configurado
      Then el lote sigue pendiente de turno, sin solicitud, conexión ni permiso de sesión propios
      And sus plazos de solicitud todavía no han empezado
      When se libera el turno y el lote de la cabeza se activa
      Then se revalidan las fuentes, la disponibilidad y la identidad antes de solicitar autorización
      And los plazos de solicitud aplicables se cuentan desde la activación del lote
      And hasta la aceptación explícita del manifiesto solo se envía la solicitud autenticada sin contenido de archivos

    @HU-05 @RF-09 @RF-17 @RF-24 @FL-06
    Scenario: Revalidar disponibilidad si el receptor se desconecta durante la espera
      Given un lote ordinario en cola para un equipo emparejado que estaba disponible
      And el destinatario deja de responder antes de que el lote tenga turno
      When el lote toma el turno y se revalida el destino
      Then se informa que el destinatario no está disponible
      And no se presenta el destino como disponible ni se transmite el manifiesto o contenido del lote

    @HU-04 @RF-06 @RF-07 @RF-09 @RF-24 @RNF-07 @FL-06
    Scenario: Bloquear la solicitud si el destino cambia de identidad mientras el lote espera
      Given un lote ordinario en cola para una identidad verificada
      And el destino presenta sin aviso otra identidad entre el encolado y la revalidación del turno
      When el lote toma su turno e intenta verificar la identidad del destinatario
      Then se informa de la discrepancia y se bloquea la solicitud de transferencia
      And no se transmiten metadatos sensibles ni contenido a la nueva identidad
      And la nueva identidad no hereda confianza ni autorización de la anterior

    @HU-05 @RF-24 @RNF-03 @AC-13
    Scenario: Rechazar el undécimo lote pendiente
      Given un dispositivo con una operación activa y 10 lotes salientes pendientes
      When el usuario intenta añadir otro lote ordinario
      Then se informa que la cola está llena
      And los 10 lotes conservan sus posiciones y contenidos
      And no se crea una nueva operación activa

    @HU-05 @RF-14 @RF-24 @AC-13
    Scenario: Cancelar un lote pendiente no autorizado
      Given una operación activa y los lotes A, B y C pendientes
      When el emisor cancela B
      Then B se retira de la cola y queda registrado como cancelado
      And no se envía ninguna solicitud para B
      And A permanece antes de C

    @HU-05 @RF-10 @RF-17 @RF-24 @RN-04 @FL-06 @AC-07 @AC-13
    Scenario: No adelantar la cabeza de la cola cuando el receptor está ocupado
      Given los lotes A y B pendientes en ese orden
      And el receptor de A está ocupado con otra operación
      When A llega a la cabeza y solicita autorización
      Then el receptor responde ocupado sin crear una cola remota
      And A espera reintento manual o cancelación
      And no se solicita autorización para B ni se transmite contenido de A
      When el receptor queda libre y el emisor reintenta A explícitamente
      Then se vuelve a solicitar autorización para A antes de B

    @HU-05 @RF-14 @RF-24 @RN-04 @AC-13
    Scenario: Liberar la cabeza ocupada al cancelar el lote
      Given el lote A en espera por ocupado y el lote B detrás de él
      When el emisor cancela A
      Then se retira A de la cola
      And B puede tomar el siguiente turno disponible

    @RF-10 @RF-24 @RN-04 @AC-07
    Scenario Outline: Responder ocupado a una nueva solicitud entrante — <estado>
      Given un dispositivo con una operación activa en estado "<estado>"
      When recibe una nueva solicitud de transferencia
      Then responde ocupado sin aceptar el nuevo lote
      And no crea una cola remota ni solapa la operación activa

      Examples:
        | estado                 |
        | preparando             |
        | pendiente de decisión  |
        | autorizada             |
        | transfiriendo          |
        | verificando            |
        | validando reanudación  |

    @HU-05 @HU-10 @RF-18 @RF-24 @RF-26 @RNF-10 @FL-06 @AC-16
    Scenario: No restaurar automáticamente la cola ordinaria tras el cierre
      Given varios lotes ordinarios pendientes antes de ser autorizados
      And existe también un lote autorizado con recuperación válida
      When se cierra inesperadamente y se vuelve a abrir LocalDrop
      Then los lotes ordinarios se registran como fallidos por cierre antes de autorizar
      And no se restauran automáticamente en la cola
      And el lote autorizado aparece por separado como recuperable
      And no se inicia ninguna transferencia automáticamente

  Rule: Pausa, interrupción y checkpoints

    @HU-07 @RF-13 @RF-25 @RF-27 @RN-08 @RN-15 @RNF-14 @FL-04 @AC-17 @parametrizable
    Scenario Outline: Pausar durante un bloque desde cualquiera de los extremos — <participante>
      Given un lote autorizado en transmisión con un archivo sintético de 500 MiB
      And existe un prefijo de 350 MiB validado y persistido por el receptor
      And se han escrito bytes posteriores que todavía no forman un checkpoint válido
      When el "<participante>" pausa la transferencia
      Then se conserva el prefijo confirmado y se descartan o truncan los bytes no confirmados
      And se cierran los recursos y se libera el turno local
      And se informa del estado pausada y del vencimiento de recuperación
      And el progreso recuperable corresponde a los 350 MiB confirmados
      And el archivo parcial no aparece como recibido válido

      Examples:
        | participante |
        | emisor       |
        | receptor     |

    @HU-09 @RF-17 @RF-27 @RN-10 @RNF-06 @FL-04 @parametrizable
    Scenario Outline: Conservar el último checkpoint ante una interrupción recuperable — <evento>
      Given un lote autorizado con un checkpoint válido y durable
      When ocurre "<evento>" durante la transmisión
      Then el lote pasa a interrupción recuperable
      And se conserva el checkpoint y se liberan los recursos locales
      And se informa del estado conocido sin afirmar que ambos extremos tienen el mismo estado
      And no se reanuda automáticamente al volver la conectividad

      Examples:
        | evento                         |
        | pérdida de Wi-Fi                |
        | vencimiento del plazo de inactividad |

    @HU-07 @RF-25 @RF-27 @RN-10 @FL-04 @parametrizable
    Scenario Outline: Reconciliar el estado cuando se pierde la notificación de pausa del <extremo>
      Given un lote autorizado con un checkpoint durable en transmisión
      When el <extremo> lo pausa y el otro dispositivo no recibe la notificación
      Then el <extremo> registra su pausa voluntaria y libera el turno manteniendo el checkpoint
      And el otro dispositivo detecta una interrupción al cesar la comunicación
      When ambos vuelven a contactar
      Then se reconcilian los estados conocidos sin perder el progreso durable ni reanudar automáticamente

      Examples:
        | extremo  |
        | emisor   |
        | receptor |

    @RF-17 @RNF-06 @parametrizable
    Scenario: No confundir una transferencia lenta con una inactiva
      Given una transferencia autorizada que continúa avanzando
      When transcurre un intervalo superior al plazo de inactividad definido sin dejar de progresar
      Then no se suspende por inactividad mientras siga avanzando

    @RF-12 @RF-27 @RN-15 @RNF-10 @RNF-14 @AC-17 @AC-19
    Scenario: Confirmar un bloque únicamente después de verificarlo y persistirlo
      Given un bloque del manifiesto autenticado con posición, longitud y hash esperados
      When el receptor recibe sus bytes y verifica su integridad
      Then no confirma el bloque antes de persistir coherentemente sus bytes y checkpoint
      When los bytes y el checkpoint quedan duraderos y coherentes
      Then puede confirmar el bloque y avanzar el offset recuperable

    @HU-13 @RF-18 @RF-26 @RF-27 @RN-15 @RN-16 @RNF-10 @RNF-14 @AC-19 @AC-21
    Scenario: Recuperar un checkpoint tras un cierre entre escritura y persistencia
      Given un checkpoint válido con bytes duraderos, prefijo verificable y evidencia durable de actividad a las 10:00:20 UTC
      And el último heartbeat confirmado fue a las 10:00:00 UTC y existen bytes posteriores al checkpoint
      When la aplicación se cierra inesperadamente sin registrar la suspensión y se vuelve a abrir con un reloj de prueba fiable
      Then valida el prefijo persistido contra los hashes esperados autenticados
      And reconcilia la longitud del temporal y trunca el exceso sin confirmar
      And ofrece recuperación manual desde el último checkpoint válido
      And calcula el vencimiento estimado a las 10:00:20 UTC del día siguiente usando la evidencia del checkpoint
      And no afirma que el archivo está completado

    @HU-13 @RF-12 @RF-26 @RF-27 @RN-15 @RNF-10 @RNF-14 @FL-08 @AC-19 @parametrizable
    Scenario: Recuperar un bloque persistido antes del cierre que impidió comunicar su confirmación
      Given un lote autorizado cuyo receptor verifica y persiste los bytes y el checkpoint coherente de un bloque
      And el receptor se cierra inesperadamente antes de comunicar la confirmación de ese bloque
      When ambos equipos están disponibles y el emisor solicita manualmente continuar y el receptor concede un consentimiento nuevo
      Then el receptor valida el prefijo durable contra el manifiesto y usa su límite de bloque como offset
      And el emisor continúa desde ese offset sin reenviar el bloque validado aunque no hubiera recibido su confirmación
      And el archivo solo se confirma tras completar y verificar su contenido

    @HU-13 @RF-26 @RF-27 @RN-15 @RNF-14 @AC-19 @AC-20
    Scenario: Invalidar un checkpoint persistido cuyo prefijo no es íntegro
      Given un lote suspendido con un checkpoint registrado
      And faltan bytes del prefijo confirmado o su hash no coincide
      When se valida el temporal después de reabrir la aplicación
      Then se invalida la recuperación del archivo parcial
      And se limpia el parcial inválido sin publicar contenido corrupto
      And no se intenta reparar bloques selectivamente
      And se conservan los archivos previamente confirmados

  Rule: Reanudación manual segura y conciliación de resultados

    @HU-07 @HU-09 @RF-15 @RF-26 @RF-27 @RN-03 @RN-15 @RN-17 @FL-08 @AC-17 @parametrizable
    Scenario: Reanudar un archivo pausado desde el offset durable
      Given un lote pausado con un archivo de 500 MiB y 350 MiB confirmados
      And el contexto sigue vigente y ambos equipos conservan las mismas identidades emparejadas
      And el original y el prefijo receptor coinciden con el manifiesto autenticado
      When el emisor solicita reanudar y la continuación llega a su turno
      And se verifica la identidad mediante una nueva conexión TLS y el receptor autoriza continuar
      Then se establece una sesión nueva vinculada al manifiesto original
      And el primer byte reenviado tiene offset 367001600
      And no se reenvían los bloques confirmados y validados
      When termina la transmisión y se comprueba el SHA-256 completo
      Then el archivo se guarda y confirma si es íntegro

    @HU-09 @RF-15 @RF-17 @RF-26 @RF-27 @RN-18 @FL-08 @AC-18 @dos_dispositivos
    Scenario: Continuar un lote tras perder Wi-Fi durante el segundo archivo
      Given un lote autorizado de tres archivos con el primero guardado y confirmado
      And el segundo tiene un checkpoint durable válido
      When se pierde la conectividad Wi-Fi y luego se restablece
      Then no se transmite contenido automáticamente
      When el emisor solicita continuar dentro del plazo y el receptor concede una autorización nueva
      Then se recupera el segundo desde el offset validado por el receptor
      And no se reenvía ni duplica el primer archivo
      When se confirman el segundo y el tercero con sus hashes correctos
      Then se completa el lote y se conserva un solo ejemplar por archivo lógico autorizado

    @HU-13 @RF-18 @RF-19 @RF-26 @RF-27 @RNF-10 @FL-08 @AC-16 @AC-19 @dos_dispositivos
    Scenario: Recuperar manualmente un lote después de cerrar ambas aplicaciones
      Given un lote autorizado con un checkpoint durable y no vencido
      When ambos equipos cierran LocalDrop durante la transferencia y vuelven a abrirlo
      Then pueden consultar el estado conocido y los datos recuperables
      And no se reanuda automáticamente ningún envío
      When el emisor solicita continuar y se verifican identidad, fuente, checkpoint y nuevo consentimiento
      Then se reanuda el mismo lote desde el offset válido
      And se mantienen sus identificadores originales y archivos confirmados

    @HU-13 @RF-26 @RN-17 @AC-19 @AC-20 @dos_dispositivos
    Scenario Outline: Recuperar el acceso a la fuente tras reiniciar — <contenido>
      Given un lote suspendido cuyo emisor perdió el permiso de lectura de la fuente al reiniciar
      And el contexto de recuperación sigue vigente
      When el emisor vuelve a seleccionar un archivo de contenido "<contenido>"
      Then el resultado de validación de la fuente es "<resultado>"
      And no se transmiten datos antes de verificar tamaño, SHA-256 y nueva autorización

      Examples:
        | contenido                         | resultado             |
        | idéntico al original               | fuente válida         |
        | distinto con igual tamaño          | recuperación bloqueada |
        | distinto con tamaño diferente      | recuperación bloqueada |

    @HU-13 @RF-15 @RF-26 @RF-27 @RN-17 @FL-08 @AC-19
    Scenario: Completar el mismo lote al volver a seleccionar una fuente idéntica
      Given un lote suspendido vigente con un checkpoint válido cuyo emisor perdió acceso al archivo al reiniciar
      When el emisor selecciona contenido idéntico al original y solicita continuar al llegar su turno
      And el receptor concede una autorización nueva tras validar identidad, manifiesto y checkpoint
      Then antes de enviar contenido se verifica que la fuente reseleccionada coincide en tamaño y SHA-256 con la original
      And se continúa el mismo lote desde el offset válido sin reenviar su prefijo
      And el archivo se guarda y confirma al verificarse completo

    @HU-09 @RF-15 @RF-26 @RF-27 @RN-15 @RN-17 @AC-20
    Scenario Outline: Rechazar una recuperación no válida — <condicion>
      Given un lote suspendido y un intento de recuperación manual
      And se detecta "<condicion>"
      When se valida la recuperación antes de transmitir
      Then no se permite continuar ese contexto inválido
      And no se escribe en posiciones arbitrarias ni se publica contenido inválido
      And no se reutiliza ninguna autorización anterior
      And se informa del fallo y se limpian parciales inválidos cuando corresponda

      Examples:
        | condicion                            |
        | fuente original modificada           |
        | prefijo confirmado alterado          |
        | hash de bloque incorrecto             |
        | offset negativo                       |
        | offset superior al tamaño autorizado  |
        | offset que salta bloques              |
        | manifiesto distinto                   |
        | contexto inexistente                  |
        | identidad remota modificada            |
        | confianza revocada                    |

    @HU-09 @RF-11 @RF-17 @RF-26 @RN-03 @RN-17 @FL-08 @AC-20
    Scenario: Ofrecer un lote nuevo si la recuperación del original no es posible
      Given un lote suspendido con archivos pendientes cuya recuperación queda invalidada por un cambio de contenido de la fuente
      When el usuario consulta el resultado de la recuperación
      Then se explica el motivo y se ofrece crear un lote nuevo para los archivos pendientes
      And no se inicia un envío automático ni se reutiliza el permiso del lote invalidado
      When el usuario elige crear el nuevo lote
      Then se exige consentimiento explícito nuevo antes de transmitir su contenido

    @HU-07 @RF-11 @RF-26 @RF-27 @RN-17 @AC-20
    Scenario: Finalizar la recuperación si el receptor rechaza la continuación
      Given un lote previamente autorizado suspendido con identidad y contexto válidos
      And el emisor ha solicitado una continuación pendiente de decisión
      When el receptor rechaza explícitamente la continuación
      Then termina la recuperación y se invalida su autorización
      And no se transmite contenido adicional y se limpian los parciales del contexto invalidado según corresponda

    @HU-07 @RF-11 @RF-26 @RN-03 @RN-17 @FL-08 @AC-17
    Scenario: Exigir un consentimiento nuevo antes de transmitir en una continuación
      Given un lote autorizado anteriormente que se encuentra suspendido
      And la identidad, el contexto y la fuente siguen siendo válidos
      When el emisor solicita continuar y todavía no recibe la decisión del receptor
      Then no se transmite contenido usando la autorización anterior
      And la continuación requiere la aceptación explícita del manifiesto original

    @HU-09 @RF-17 @RF-26 @RF-27 @RN-16 @FL-08 @AC-21
    Scenario: Mantener un contexto válido ante pérdida de conexión durante la negociación
      Given un lote suspendido todavía vigente
      When se intenta continuar y se pierde la conectividad antes de reanudar efectivamente
      Then no se inicia la transmisión
      And el contexto permanece recuperable mientras sea válido
      And el vencimiento original no se modifica
      And se requiere otra acción manual para continuar

    @HU-07 @RF-19 @RF-26 @FL-08
    Scenario: Solicitar la reanudación desde el receptor sin iniciar el envío
      Given el receptor muestra un lote suspendido recuperable
      When el receptor solicita su reanudación
      Then se requiere una acción del emisor para encolar la continuación
      And la solicitud del receptor no inicia por sí sola el envío de contenido

    @HU-09 @RF-12 @RF-16 @RF-18 @RF-26 @RN-18 @FL-05 @FL-08
    Scenario: Reconciliar la primera confirmación persistida antes de enviar el siguiente archivo
      Given un lote de tres archivos suspendido con recuperación vigente
      And el receptor verificó y guardó el primero y persistió su confirmación, pero el emisor no la recibió
      And el segundo y el tercero siguen sin iniciar
      When el emisor toma turno para una continuación autenticada con nuevo consentimiento
      Then se reconcilia la confirmación persistida antes de iniciar el segundo archivo
      And el primero permanece guardado en un solo ejemplar sin publicarlo de nuevo ni reenviar su contenido
      And el lote solo consta como completado cuando los tres archivos tienen confirmación verificable

    @HU-09 @RF-16 @RF-18 @RF-26 @RN-18 @FL-05 @FL-08 @AC-12
    Scenario: Reconciliar la última confirmación persistida sin reenviar contenido
      Given un lote suspendido con contexto vigente y todos sus archivos guardados
      And el receptor conserva evidencia persistida del último archivo cuya confirmación perdió el emisor
      When se realiza una continuación autenticada con nuevo consentimiento
      Then se reconcilia la confirmación existente sin guardar ni reenviar ese archivo otra vez
      And solo se declara completado si todos los archivos tienen confirmación verificable

    @RF-16 @RF-26 @RF-27 @RN-17 @RN-18 @FL-08 @AC-19 @AC-20
    Scenario Outline: Validar solo fuentes necesarias tras comprobar recibos — <caso>
      Given un lote recuperable autenticado con un archivo confirmado y otro pendiente
      And se obtiene un recibo durable autorizado para el primer archivo
      And <condicion>
      When ambos extremos comprueban vigencia y el receptor da nuevo consentimiento
      Then <resultado>
      And el primer archivo confirmado no se reabre, se retransmite ni se publica de nuevo

      Examples:
        | caso                                  | condicion                                              | resultado                                                              |
        | original confirmado borrado            | se borró el original del primer archivo                | el emisor valida el pendiente y continúa desde el checkpoint           |
        | original confirmado cambiado          | se modificó el original del primer archivo             | el emisor valida el pendiente y continúa desde el checkpoint           |
        | original pendiente inaccesible        | no se puede abrir ni reseleccionar la fuente pendiente | se bloquea la carga y se informa que falta una fuente válida           |
        | fuente pendiente reseleccionada       | se reseleccionó contenido pendiente idéntico            | el emisor verifica su tamaño, hash y estabilidad antes de continuarlo  |

    @RF-16 @RF-17 @RF-26 @RN-16 @RN-18 @FL-05 @AC-12 @AC-21
    Scenario Outline: Resolver un último recibo perdido con receptor terminal — <caso>
      Given un lote cuyo último archivo se guardó y cuyo éxito receptor está persistido
      And el emisor perdió el último recibo y tiene vigencia local cuando es comprobable
      And ambos pares conservan la misma identidad de confianza
      And <condicion>
      When el emisor intenta aclarar manualmente el resultado si perdió el alcance inmediato
      Then <resultado>
      And el receptor conserva su éxito y los archivos guardados
      And no se transmiten archivos ni se inicia otra ventana de recuperación

      Examples:
        | caso                       | condicion                                                     | resultado                                                                      |
        | lectura inmediata vigente  | el alcance original sigue vigente antes de 30 s               | puede consultar el recibo del mismo intento                                     |
        | socket HTTP cerrado        | cerró un HTTP normal y el alcance original aún es válido      | puede consultar con otra conexión autenticada dentro del mismo alcance         |
        | permiso lógico perdido     | se invalidó el permiso lógico inmediato                       | exige nueva conexión, vigencia local y consentimiento para la consulta detallada |
        | lectura inmediata vencida  | pasaron exactamente 30 s desde el commit terminal             | el permiso inmediato expiró y solo cabe conciliación manual válida             |
        | originales inaccesibles    | todas las fuentes originales faltan y R conserva recibos      | con nueva autorización y recibos verificados se completa sin abrir originales  |
        | antes del límite terminal  | la nueva conciliación elegible ocurre antes de 24 h de R      | con el nuevo consentimiento se comprueban todos los recibos                     |
        | límite terminal exacto     | se alcanzan 24 h desde el commit de R sin prueba suficiente   | se bloquea la lectura detallada y E queda no confirmado                         |
        | vigencia indeterminada     | el reloj local de R impide comprobar la vigencia              | se bloquea la lectura, se conserva el plazo fijado y no se declara éxito de E    |

    @RF-16 @RF-17 @RF-26 @RN-18 @FL-05 @AC-12
    Scenario: No declarar éxito si la reconciliación no puede determinar el resultado final
      Given una confirmación final perdida y un intento de reconciliación
      And no puede comprobarse el resultado final ni recuperarse válidamente el contexto
      When termina la reconciliación
      Then el emisor conserva el estado no confirmada
      And no trata el resultado indeterminado como un parcial reanudable
      And no reenvía el contenido automáticamente

  Rule: Interacción entre recuperación, FIFO y cuotas

    @HU-05 @HU-07 @RF-24 @RF-25 @RN-04 @FL-06 @AC-22
    Scenario: Liberar el turno de FIFO al suspender un lote
      Given el lote A activo y los lotes B y C pendientes en ese orden
      When se pausa A y se cierran sus recursos
      Then se libera el turno para B sin solapar operaciones activas
      And C permanece pendiente detrás de B hasta su turno

    @HU-05 @HU-07 @RF-24 @RF-26 @RF-27 @RN-04 @RN-16 @FL-06 @FL-08 @AC-22
    Scenario: Incorporar una continuación al final de FIFO con su vencimiento original
      Given B está activo, C está pendiente y A está suspendido con contexto vigente
      When el emisor solicita reanudar A mientras B sigue activo
      Then A se añade detrás de C y conserva su contexto y vencimiento
      When B y C terminan y la continuación de A llega a su turno
      Then A requiere validación y autorización nueva antes de transmitir
      And nunca se solapan operaciones activas

    @RF-24 @RF-26 @RF-27 @RN-04 @RNF-03 @AC-22
    Scenario: No perder el contexto válido cuando la cola está llena
      Given un lote suspendido vigente y una cola con 10 lotes pendientes
      When el emisor solicita reanudar ese lote
      Then se informa de que no hay capacidad para encolar la continuación
      And el contexto sigue suspendido y conserva su vencimiento
      And no se elimina ni adelanta ningún lote pendiente

    @RF-17 @RF-24 @RF-26 @RF-27 @RN-16 @AC-22
    Scenario: Esperar reintento manual cuando el receptor está ocupado al continuar
      Given una continuación vigente en la cabeza de la cola
      And el receptor está ocupado
      When el emisor solicita continuar
      Then no se concede autorización de sesión ni se transmite contenido
      And la cabeza espera reintento manual o cancelación sin adelantar los siguientes
      And se mantiene el vencimiento original del contexto

    @RF-10 @RF-27 @RNF-03 @RNF-14 @AC-22
    Scenario Outline: Rechazar una nueva operación que no puede reservar capacidad para suspensión — <limite>
      Given un dispositivo con recuperaciones suspendidas válidas
      And la capacidad necesaria para suspender una nueva operación excedería "<limite>"
      When se intenta autorizar una nueva operación
      Then se rechaza con una explicación de capacidad insuficiente
      And no se eliminan parciales ni contextos válidos de otras operaciones sin consentimiento
      And no se transmite contenido de la operación rechazada

      Examples:
        | limite                              |
        | 10 contextos suspendidos             |
        | 1073741824 bytes de archivos parciales |

    @RF-10 @RF-25 @RF-27 @RNF-03 @AC-22
    Scenario: Reservar capacidad para suspender una operación activa
      Given un lote nuevo sin autorizar y espacio y cuota suficientes para sus bytes y para suspenderlo
      When el receptor comprueba la capacidad disponible antes de autorizar
      Then se reserva capacidad para el contexto y el parcial de la operación antes de recibir contenido
      When se autoriza la operación, comienza la recepción y el lote se pausa
      Then se conserva el checkpoint suspendido dentro de los límites del dispositivo
      And no se borra ningún contexto ni parcial válido de otras operaciones

    @RF-26 @RF-27 @RNF-03 @AC-22
    Scenario: Permitir continuar un contexto existente cuando respeta las cuotas
      Given un dispositivo con el máximo permitido de contextos suspendidos
      And uno de esos contextos sigue vigente y puede continuar dentro de las cuotas y el espacio disponible
      When se solicita y valida manualmente la continuación de ese contexto existente
      Then no se rechaza únicamente por haber alcanzado la cantidad máxima de contextos suspendidos
      And no se crea otro contexto lógico ni se exceden las cuotas
      And se exige el nuevo consentimiento del receptor

    @HU-09 @RF-17 @RF-26 @RF-27 @RNF-03 @FL-08 @AC-22
    Scenario Outline: Detener la validación de una continuación sin <recurso>
      Given un lote suspendido vigente con fuente, identidad y prefijo válidos
      And el receptor conserva parciales verificados de otros lotes
      And desde la suspensión ha dejado de disponer de <recurso> para continuar ese lote
      When el emisor pide continuar y al tomar turno el receptor revalida el espacio y las cuotas
      Then se informa la causa y no se autoriza la continuación mientras falte capacidad
      And no se transmite contenido de la continuación ni se publica su parcial
      And los parciales verificados de los otros lotes se conservan

      Examples:
        | recurso                                        |
        | espacio de almacenamiento para los datos nuevos |
        | cuota para el aumento de parciales de ese lote  |

    @RF-17 @RF-27 @RN-08 @RN-13 @RNF-03 @AC-22
    Scenario Outline: Detener una recepción sin recuperación válida por <causa>
      Given un lote autorizado que ya confirmó su primer archivo y está recibiendo el segundo
      And hay parciales verificados de otros lotes
      And durante la recepción surge <causa> que impide persistir más bloques y no queda un contexto válido para ese lote
      When el receptor vuelve a verificar espacio y cuotas antes de conservar más bytes
      Then se informa la falta de capacidad, se detiene el lote y se invalida su permiso restante
      And el segundo archivo no se confirma ni se publica y su parcial inválido se limpia
      And se conservan el primer archivo confirmado y los parciales válidos de los otros lotes

      Examples:
        | causa                                    |
        | falta de espacio para la escritura       |
        | falta de cuota para conservar el parcial |

  Rule: Vencimiento de recuperación y limpieza de parciales

    @HU-09 @RF-26 @RF-27 @RN-16 @RNF-14 @AC-21
    Scenario Outline: No renovar el vencimiento de una suspensión por intentos sin éxito — <evento>
      Given un lote suspendido a las 10:00 del día de prueba
      And su vencimiento persistido es a las 10:00 del día siguiente
      When ocurre "<evento>" sin que la transferencia se reanude efectivamente
      Then el vencimiento permanece a las 10:00 del día siguiente

      Examples:
        | evento                         |
        | un intento de conexión fallido |
        | un reinicio de la aplicación    |
        | una espera en cola FIFO         |
        | una respuesta de receptor ocupado |
        | una negociación con consentimiento nuevo sin reanudación efectiva |

    @HU-09 @RF-25 @RF-26 @RF-27 @RN-16 @RNF-09 @RNF-14 @AC-21
    Scenario: Expirar una recuperación al cumplir 24 horas con la aplicación abierta
      Given un lote con un archivo confirmado y un parcial recuperable, cuyo último heartbeat durable fue a las 09:59:30 UTC
      When la suspensión efectiva queda registrada a las 10:00:00 UTC
      Then la interfaz muestra un vencimiento exacto a las 10:00:00 UTC del día siguiente
      When el reloj de prueba alcanza ese vencimiento
      Then se invalida la recuperación y se registra su expiración
      And se elimina el parcial local sin borrar el archivo confirmado
      And no se admite una continuación de ese contexto

    @HU-13 @RF-26 @RF-27 @RN-16 @RNF-10 @AC-21
    Scenario: Limpiar recuperaciones vencidas al abrir la aplicación
      Given un lote suspendido y la aplicación cerrada durante más de 24 horas desde esa suspensión
      When se abre LocalDrop después del vencimiento
      Then se invalida el contexto y se limpia el parcial local antes de admitir reanudaciones
      And no se inicia una transferencia automática
      And se conservan archivos confirmados e historial pertinente

    @RF-24 @RF-26 @RF-27 @RN-16 @AC-21 @AC-22
    Scenario: Rechazar una continuación que vence mientras espera su turno
      Given una continuación en cola cuyo contexto todavía está vigente al encolarse
      When alcanza su turno después de vencer las 24 horas de suspensión
      Then se rechaza la recuperación vencida
      And no se transmite contenido
      And se limpia el parcial local según corresponda y se libera la cola

    @RF-25 @RF-26 @RF-27 @RN-16 @AC-21
    Scenario: Iniciar un plazo nuevo solo tras una reanudación efectiva y otra suspensión
      Given un lote suspendido a las 10:00 con un plazo de 24 horas
      And a las 12:00 se reanuda efectivamente con una sesión autorizada nueva y evidencia durable de trabajo real
      When se vuelve a suspender a las 13:00 de ese día
      Then se registra una nueva suspensión efectiva a las 13:00
      And su vencimiento es a las 13:00 del día siguiente

    @RF-27 @RN-16 @RNF-09 @RNF-10 @AC-21 @parametrizable
    Scenario: Informar un vencimiento estimado tras un cierre entre heartbeats
      Given un lote sintético autorizado con última actividad válida persistida a las 10:00:30 UTC
      And la siguiente oportunidad de heartbeat en el reloj de prueba es a las 10:01:00 UTC
      When el proceso muere a las 10:00:46 UTC sin registrar la suspensión y se reabre con hora fiable
      Then el vencimiento es a las 10:00:30 UTC del día siguiente
      And la interfaz lo rotula como estimado y avisa que el plazo puede ser inferior a 24 horas desde el cierre real

    @RF-27 @RN-16 @RNF-10 @RNF-14 @AC-21
    Scenario: Usar la última evidencia confirmada cuando falla un heartbeat
      Given un contexto autorizado con evidencia válida confirmada a las 10:00:00 UTC
      When falla la transacción del heartbeat siguiente y el proceso muere sin confirmar otra muestra ni registrar suspensión
      Then tras reabrir con un reloj fiable el vencimiento estimado es a las 10:00:00 UTC del día siguiente
      And el registro fallido no cambia el offset durable

    @HU-13 @RF-26 @RF-27 @RN-16 @RNF-10 @FL-08 @AC-19 @AC-21
    Scenario: Continuar desde offset cero después de un cierre tras la aceptación
      Given la aceptación inicial conocida por ambos equipos y el registro durable del receptor a las 10:00:00 UTC
      And todavía no se ha recibido ningún bloque
      When el receptor se cierra sin registrar la suspensión y se vuelve a abrir con un reloj fiable
      Then conserva el offset cero y un vencimiento estimado a las 10:00:00 UTC del día siguiente
      When el emisor solicita continuar dentro de la vigencia local de ambos equipos
      Then se exige un consentimiento nuevo antes de admitir el primer bloque

    @RF-27 @RN-16 @RNF-10 @AC-21
    Scenario: Rechazar un heartbeat tardío de una generación anterior
      Given un lote sintético suspendido con evidencia y vencimiento persistidos para la generación 8
      When se intenta persistir una muestra tardía de la generación 7 para el mismo lote
      Then se conservan el estado, la evidencia temporal y el vencimiento de la generación 8

    @RF-26 @RF-27 @RN-16 @RNF-09 @RNF-10 @AC-21
    Scenario Outline: Bloquear la continuación con un retroceso de reloj tras <tipo>
      Given un parcial validado y privado con evidencia registrada a las 10:00:00 UTC y vencimiento a las 10:00:00 UTC del día siguiente
      When tras <tipo> el reloj civil de prueba indica las 09:00:00 UTC del día de la evidencia
      Then la aplicación informa que la vigencia es indeterminada y ofrece cancelación definitiva
      And bloquea la continuación sin cambiar el vencimiento ni limpiar el parcial por expiración

      Examples:
        | tipo                         |
        | un reinicio de la aplicación |
        | un reinicio del dispositivo  |

    @RF-26 @RF-27 @RN-16 @RNF-03 @RNF-14 @AC-21 @AC-22
    Scenario Outline: Contar parciales y contextos de vigencia indeterminada en la cuota — <limite>
      Given contextos de vigencia indeterminada con parciales propios privados y verificados
      And su retención agota "<limite>"
      When llega una solicitud que necesita reservar más de esa capacidad
      Then se rechaza la nueva operación con una explicación de cuota
      And los contextos indeterminados siguen bloqueados y sus parciales se conservan
      And ningún otro parcial válido se elimina para liberar espacio

      Examples:
        | limite                          |
        | 10 contextos suspendidos        |
        | 1073741824 bytes de parciales   |

    @RF-14 @RF-26 @RF-27 @RN-13 @RN-16 @RNF-09 @AC-06 @AC-21
    Scenario: Cancelar definitivamente una recuperación de vigencia indeterminada
      Given un lote bloqueado por vigencia indeterminada con un parcial propio y un archivo confirmado
      And se conserva un parcial válido de otro lote
      When el usuario elige cancelar definitivamente
      Then se invalida su recuperación y se elimina el parcial propio de la operación cancelada
      And se conservan el archivo confirmado y el parcial válido del otro lote

    @RF-26 @RF-27 @RN-16 @RNF-09 @RNF-10 @FL-08 @AC-21
    Scenario Outline: Evaluar el mismo vencimiento al recuperarse la coherencia temporal — <resultado>
      Given un lote bloqueado por vigencia indeterminada con vencimiento persistido el D2 a las 10:00:00 UTC, donde D2 es el día siguiente a la suspensión
      When el reloj local de prueba vuelve a ser coherente y marca "<hora>" UTC del D2
      Then se aplica "<resultado>" a partir del vencimiento ya fijado
      And no se crea otro plazo ni se inicia contenido automáticamente

      Examples:
        | hora     | resultado                                                     |
        | 09:30:00 | posibilidad de solicitar una continuación con nuevo consentimiento |
        | 10:00:00 | expiración y limpieza del parcial propio                     |

    @RF-26 @RF-27 @RN-16 @FL-08 @AC-21
    Scenario: Aplicar la vigencia local cuando los relojes de los pares difieren
      Given que el emisor conserva un contexto vigente y el reloj local coherente del receptor acredita que el suyo venció
      When el emisor solicita continuar y comunica su información temporal
      Then el receptor rechaza la continuación por su propio vencimiento
      And ningún valor temporal remoto extiende el plazo local

    @RF-26 @RF-27 @RN-16 @RNF-09 @AC-21
    Scenario: Mantener la vigencia UTC al cambiar solo la zona horaria
      Given un contexto vigente con vencimiento persistido en UTC y un reloj de prueba coherente
      When cambia la zona horaria local sin cambiar el instante del reloj
      Then se mantiene el instante UTC y se ajusta su presentación a la zona local
      And el contexto no se bloquea por ese cambio por sí solo

  Rule: Cancelación definitiva y estados terminales

    @HU-07 @RF-14 @RF-17 @RF-27 @RN-13 @RN-17 @FL-04 @AC-06 @AC-14
    Scenario Outline: Cancelar definitivamente un lote activo o suspendido — <estado> / <participante>
      Given un lote autorizado en estado "<estado>"
      And contiene un archivo confirmado y un archivo parcial no confirmado
      And ambos extremos pueden comunicarse
      When el "<participante>" cancela definitivamente el lote
      Then se invalida la recuperación y se registra la cancelación
      And se limpia el parcial y se cierran los recursos asociados
      And no se inicia ningún archivo pendiente
      And se conserva el archivo confirmado y se muestra el resultado parcial
      And ese lote no puede reanudarse

      Examples:
        | estado        | participante |
        | transfiriendo | emisor       |
        | transfiriendo | receptor     |
        | pausada       | emisor       |
        | interrumpida  | receptor     |

    @HU-07 @RF-14 @RF-27 @RN-13 @RN-17 @RNF-10 @FL-04 @AC-06
    Scenario Outline: Cancelar definitivamente con el otro extremo desconectado desde <quien_cancela>
      Given un lote suspendido con un archivo confirmado y un parcial en el receptor
      And el <quien_cancela> no puede contactar con el <otro_extremo>
      When el <quien_cancela> cancela definitivamente y después reinicia LocalDrop
      Then la cancelación local sigue registrada y la recuperación queda invalidada
      And no conserva parciales locales no confirmados de ese lote y mantiene los archivos confirmados
      And no afirma que se haya limpiado el otro extremo mientras sigue desconectado
      When en el primer contacto el <otro_extremo> <intento_remoto> para el mismo lote
      Then el <quien_cancela> rechaza la continuación y comunica la cancelación sin transmitir contenido del lote
      And el <otro_extremo> elimina su parcial no confirmado si lo conserva
      And el archivo confirmado en el receptor permanece intacto

      Examples:
        | quien_cancela | otro_extremo | intento_remoto                              |
        | emisor        | receptor     | pide al emisor que reanude la transferencia |
        | receptor      | emisor       | envía una solicitud de continuación         |

    @RF-14 @RF-27 @RN-16 @RN-17 @AC-06 @AC-21
    Scenario: Limpiar el parcial remoto si no llega la notificación de cancelación
      Given una cancelación definitiva registrada en un extremo desconectado
      And el otro extremo conserva un contexto suspendido sin recibir la cancelación
      When vence su plazo de recuperación y la aplicación está abierta o se vuelve a abrir
      Then se invalida el contexto y se limpia su parcial local
      And no se admite reanudar ese lote

    @RF-14 @RF-16 @RN-07 @RN-13 @AC-06 @AC-14
    Scenario: Conservar un archivo confirmado frente a una cancelación tardía
      Given un lote con un archivo ya confirmado y otro pendiente de verificación
      When el receptor confirma el archivo actual antes de resolver una cancelación concurrente
      Then conserva ambos archivos confirmados y sus resultados
      And no inicia los archivos restantes si la cancelación sigue siendo aplicable

    @RF-14 @RF-16 @RN-07 @RN-13 @RN-17 @AC-06 @AC-14
    Scenario: Invalidar el archivo pendiente cuando la cancelación se confirma primero
      Given un lote activo con el primer archivo guardado y confirmado
      And el archivo actual está completo en su temporal, todavía sin publicar ni confirmar
      When el receptor confirma la cancelación antes de confirmar el guardado del archivo actual
      Then el archivo actual no se confirma ni se publica y se limpia su temporal
      And se invalida el permiso restante y no comienzan los archivos siguientes
      And el primer archivo se conserva y el lote muestra un resultado parcial cancelado

    @HU-09 @RF-14 @RF-17 @RF-26 @RN-03 @RN-17
    Scenario Outline: No reactivar una operación terminal — <estado>
      Given un lote cuyo estado terminal es "<estado>"
      When el usuario intenta recuperar ese mismo lote
      Then no se reutilizan sus identificadores para reiniciar una transferencia terminal
      And no se reutiliza la autorización anterior
      And un nuevo intento de enviar archivos requiere un lote nuevo y consentimiento nuevo

      Examples:
        | estado       |
        | completada   |
        | cancelada    |
        | rechazada    |
        | expirada     |
        | fallida      |
        | no confirmada |

    @RF-11 @RF-14 @RF-17 @RN-03 @RN-13 @RNF-10 @FL-04 @AC-06
    Scenario Outline: Arbitrar la oferta en tránsito y la cancelación — <caso>
      Given el emisor canceló definitivamente un lote con oferta en tránsito
      And ambos extremos están emparejados con identidad vigente
      And <intercalacion>
      When el receptor procesa la oferta y el mando que logra recibir
      Then <resultado>
      And el emisor nunca usa la aceptación tardía ni transmite contenido

      Examples:
        | caso                            | intercalacion                                                | resultado                                                                 |
        | cancelación llega primero        | se registra la barrera antes de admitir la oferta            | se rechaza la oferta tardía sin presentar diálogo                         |
        | oferta llega primero             | ya se admitió la oferta cuando llega la cancelación          | se cierra el diálogo o se invalida su aceptación si ya se registró         |
        | fallo de persistencia            | falla el registro receptor de la barrera anticipada          | se conserva el terminal emisor y se informa incertidumbre remota          |
        | capacidad de barreras agotada     | el receptor no tiene capacidad para otra barrera anticipada  | se preservan las barreras existentes y se informa incertidumbre remota    |
        | reinicio y borrado de historial   | el receptor reinició tras persistir la barrera y borró historial | la oferta tardía sigue bloqueada sin reactivar ni duplicar efectos     |

  Rule: Historial, persistencia y privacidad

    @HU-10 @RF-18 @RF-19 @RN-10 @RNF-10 @AC-08
    Scenario Outline: Consultar el resultado <resultado> después de reiniciar
      Given un historial que contiene un lote con resultado "<resultado>" y detalles por archivo
      When el usuario cierra y abre LocalDrop y consulta el historial
      Then conserva el estado conocido, fecha, dispositivo, dirección y manifiesto del lote
      And muestra los estados individuales y las métricas disponibles
      And un resultado parcial o no confirmado no se presenta como éxito global

      Examples:
        | resultado                      |
        | completada                     |
        | rechazada                      |
        | expirada                       |
        | cancelada con archivos confirmados |
        | fallida con archivos confirmados   |
        | no confirmada                  |

    @HU-10 @HU-13 @RF-18 @RF-19 @RF-26 @RF-27 @RNF-10 @AC-08 @AC-19
    Scenario: Distinguir resultados recuperables en el historial
      Given un lote autorizado suspendido cuyo contexto sigue vigente
      When el usuario consulta el historial tras reabrir la aplicación
      Then se muestra su estado recuperable, checkpoint y vencimiento
      And se ofrecen las acciones de recuperación aplicables al rol y la cancelación definitiva
      And no se confunde el resultado suspendido con un fallo terminal

    @HU-10 @RF-19 @AC-08
    Scenario: Eliminar un registro terminal sin borrar los archivos recibidos
      Given un registro terminal y un archivo recibido que sigue disponible
      When el usuario elimina el registro del historial
      Then se elimina el registro solicitado
      And no se borra el archivo recibido

    @HU-10 @RF-19 @RF-14 @RF-27 @AC-08
    Scenario: Exigir cancelación antes de eliminar un registro recuperable
      Given un registro de historial con recuperación válida
      When el usuario intenta eliminarlo sin cancelar la operación
      Then se exige cancelar primero la recuperación
      And no se descarta silenciosamente el contexto recuperable

    @HU-10 @RF-19 @AC-08
    Scenario: Consultar un archivo recibido que fue eliminado externamente
      Given un registro de recepción completada cuyo archivo ya no existe en el destino
      When el usuario consulta el registro o intenta acceder al archivo
      Then se conserva el historial
      And se informa de que el archivo ya no está disponible

    @HU-10 @RF-18 @RF-19 @RF-20 @RN-11 @RNF-07 @RNF-13 @AC-08
    Scenario: No exponer secretos ni contenido en historial o diagnóstico
      Given transferencias de prueba con credenciales, claves y tokens sintéticos de uso interno
      When se consultan historial, configuración persistente ordinaria y registros de diagnóstico
      Then el historial y los registros de diagnóstico no contienen contenido de archivos, credenciales, claves privadas ni tokens de sesión
      And la configuración ordinaria no conserva secretos ni claves privadas en texto plano
      And las métricas permanecen locales
      And no se registran secretos en los mensajes de descubrimiento

  Rule: Contacto autenticado y ciclo de vida de credenciales

    @RF-05 @RF-06 @RF-21 @RF-23 @RNF-07 @FL-01 @FL-07 @AC-02 @AC-09 @AC-15
    Scenario Outline: Distinguir referencia de contacto y compatibilidad — <caso>
      Given un endpoint candidato sin confianza persistente
      And <condicion>
      When se comprueba el contacto
      Then <resultado>
      And no se solicita un lote ni se transmite contenido

      Examples:
        | caso               | condicion                                                   | resultado                                                         |
        | TCP alcanzable     | solo se pudo establecer TCP por IP                          | se informa compatibilidad indeterminada                          |
        | IP con OOB         | ambos usuarios verificaron UUID y huellas independientemente | se comprueba compatibilidad en el contacto restringido           |
        | QR con OOB inversa | el lector cotejó al generador y este cotejó al lector        | se comprueba contacto QR con ambos extremos verificados          |
        | servicio distinto  | el contacto autorizado acredita protocolo incompatible      | se informa incompatibilidad sin afirmar confianza                |
        | pin discrepante    | la credencial no coincide con la referencia del otro equipo | se bloquea el contacto autenticado                               |

    @RF-06 @RF-07 @RNF-07 @RNF-10 @FL-01 @AC-03
    Scenario Outline: Resolver el resultado local de emparejamiento — <caso>
      Given un intento autenticado de emparejamiento sin confianza anterior
      And <condicion>
      When los equipos resuelven las decisiones y la persistencia de ese intento
      Then <resultado>

      Examples:
        | caso                   | condicion                                                           | resultado                                                           |
        | confirmación unilateral | solo un usuario confirma                                            | ningún extremo habilita intercambio sensible                        |
        | rechazo unilateral      | un usuario rechaza                                                  | ese intento no completa confianza bilateral                         |
        | confirmación bilateral  | ambos confirman y ambos commits locales tienen éxito                 | se permite comprobar una conexión bilateral nueva de confianza      |
        | respuesta perdida       | se pierde el resultado tras commit remoto dentro del plazo original | solo se consulta el resultado atribuible sin renovar la ventana      |
        | fallo de commit         | falla la persistencia en un extremo                                 | se informa fallo local y la asimetría no habilita datos sensibles   |
        | plazo residual vencido  | se cumple el límite original sin resultado comprobado               | se exige nueva verificación manual                                  |
        | reinicio                | un extremo reinicia antes de resolver el intento                    | se retira la consulta efímera y se preservan hechos ya durables      |

    @RF-07 @RF-16 @RF-17 @RF-26 @RF-27 @RN-17 @RN-18 @RNF-07 @AC-20
    Scenario Outline: Retirar el alcance de una credencial que deja de ser vigente — <caso>
      Given dos equipos previamente emparejados y evidencia local del lote
      And <condicion>
      When el extremo comprueba la vigencia de la credencial
      Then <resultado>
      And se conservan los archivos ya confirmados

      Examples:
        | caso                      | condicion                                                     | resultado                                                                      |
        | antes de iniciar          | la credencial está vencida al pedir inicio                    | se rechaza ese inicio sin transmitir contenido                                 |
        | transferencia activa      | vence una credencial con un bloque en curso                   | se detienen efectos nuevos y se resuelve el trabajo ya admitido sin ACK vencido |
        | recibo inmediato          | vence la credencial durante la lectura terminal inmediata     | se retira la salida pendiente sin cambiar el terminal confirmado               |
        | credencial sustituida     | el par presenta otra credencial tras solicitar la continuación | se exige nuevo emparejamiento sin transferir la recuperación anterior          |

    @RF-02 @RF-14 @RN-13 @RNF-03 @AC-06
    Scenario: La cuota de anticipados no consume la reserva de cancelaciones conocidas
      Given un equipo con el cupo de marcadores anticipados agotado y recursos reservados para un lote suspendido conocido
      When recibe un pedido anticipado nuevo y una cancelación autenticada del lote conocido
      Then rechaza el anticipado sin retirar marcadores previos
      And el mando conocido utiliza su reserva independiente y conserva archivos confirmados
      And el emisor del anticipado conserva solo su cancelación local y la incertidumbre remota

    @RF-06 @RF-09 @RNF-07 @AC-03
    Scenario: El emisor espera a comprobar la confianza del otro equipo
      Given un emisor que confía localmente en el receptor y tiene un lote preparado
      And el receptor no reconoce la credencial o su confirmación de confianza no llega completa
      When el emisor intenta iniciar la solicitud
      Then no transmite el manifiesto ni archivos
      And no se abre un diálogo de consentimiento por esa solicitud

    @RF-02 @RF-06 @RF-14 @RNF-07 @AC-06
    Scenario: Un equipo oculto recibe una cancelación conocida después de reconectar
      Given un lote suspendido conocido por ambos equipos y un destinatario del mando que está oculto
      And el otro equipo conserva una cancelación local pendiente de comunicar
      When los equipos vuelven a comprobar la confianza bilateral y el origen comunica la cancelación
      Then el destinatario aplica la cancelación atribuible y conserva los archivos confirmados
      And permanece oculto y no admite una oferta nueva

    @RF-06 @RF-07 @RF-26 @RNF-07 @AC-12
    Scenario: Una conexión nueva exige volver a comprobar confianza
      Given un lote recuperable cuyo emisor había comprobado la confianza bilateral en una conexión cerrada
      When el usuario solicita continuar pero la confianza del nuevo contacto no se confirma
      Then no se concede permiso nuevo ni se envían metadatos sensibles o archivos
      And la comprobación anterior no inicia la continuación
