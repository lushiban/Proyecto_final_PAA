# language: es
Característica: Evolución LocalDrop v2 autorizada
  Los escenarios especifican oráculos; su ejecución se registra en evidencias/v2.

  @V2-F0-01
  Escenario: Recibo perdido no ocupa el anfitrión indefinidamente
    Dado un archivo descargado y verificado sin recibo final
    Cuando transcurren sesenta segundos
    Entonces la operación queda sin confirmar y se libera el cupo
    Y el archivo publicado localmente permanece disponible

  @V2-F0-02
  Escenario: Compatibilidad mantiene la caducidad de v1
    Dado un envío v1 aceptado y un token que caduca durante el contenido
    Cuando se verifica la autorización antes de publicar
    Entonces no se publica contenido no autorizado ni se afirma éxito

  @V2-F1-01
  Esquema del escenario: Interfaz accesible y adaptable
    Dada una ventana de <ancho> píxeles lógicos con texto al doscientos por ciento
    Cuando navego por Dispositivos, Transferencias e Historial
    Entonces no hay desbordamientos y todas las operaciones existentes son accesibles
    Ejemplos:
      | ancho |
      | 360   |
      | 839   |
      | 840   |
      | 1280  |

  @V2-F2-01
  Escenario: Canje atómico y sesión independiente del QR
    Dado un QR v2 válido verificado fuera de banda
    Cuando dos peticiones intentan canjear su token
    Entonces solo una obtiene sesión y ninguna obtiene credenciales antes de verificar TLS
    Y caducar el QR no invalida la transferencia de esa sesión

  @V2-F2-02
  Escenario: Reconexión de eventos y recibo tardío
    Dada una oferta cuya notificación se perdió
    Cuando el cliente reconecta y obtiene el estado HTTPS
    Entonces muestra la oferta exactamente una vez
    Y un recibo tardío repetido no duplica el historial

  @V2-F2-03
  Escenario: Límites y caducidad no se evaden con ping
    Dada una sesión sin actividad autorizada
    Cuando solo intercambia latidos durante treinta minutos
    Entonces caduca y se cierra su canal de eventos
    Y los mensajes y las colas nunca superan los límites contratados

  @V2-F3-01 @fisica
  Escenario: Descubrimiento no confiere confianza
    Dados dos anfitriones con igual nombre y un anuncio falso
    Cuando Android busca en la LAN de referencia
    Entonces distingue servicios sin enviar credenciales y solicita QR al seleccionar
    Y descubre en diez segundos o menos en diecinueve de veinte intentos

  @V2-F3-02
  Escenario: Permisos y multicast degradados
    Dado multicast bloqueado o permiso de LAN denegado
    Cuando se abre Dispositivos
    Entonces se explica la situación y se conserva QR/manual cuando hay conectividad autorizada

  @V2-F4-01
  Escenario: Migración y recuperación de estado
    Dada una base v1 con historial y ajustes y una operación v2 interrumpida
    Cuando se migra y reinicia
    Entonces conserva todos los registros previos y parciales válidos
    Y las credenciales no aparecen en texto claro

  @V2-F4-02
  Escenario: Espacio y retención
    Dado espacio insuficiente o una operación expirada
    Cuando se reserva o limpia almacenamiento
    Entonces no se admite escritura sin margen ni se borran archivos publicados

  @V2-F5-01
  Escenario: Manifiesto y bloques verificados
    Dada una instantánea con manifiesto canónico inmutable
    Cuando se envía un bloque alterado, duplicado o de índice incorrecto
    Entonces solo el duplicado idéntico confirmado es idempotente
    Y el contenido inválido nunca se publica

  @V2-F5-02 @fisica
  Esquema del escenario: Diez GiB recuperables
    Dado un archivo de diez GiB enviado en dirección <direccion>
    Cuando se interrumpen red y procesos y se reinician ambos equipos
    Entonces un nuevo emparejamiento y consentimiento recupera solo bloques ausentes o dañados
    Y el archivo final coincide en tamaño y SHA-256 con el origen
    Ejemplos:
      | direccion       |
      | Android-Windows |
      | Windows-Android |

  @V2-F5-03
  Escenario: Caída durante publicación
    Dado un proceso que cae entre rename y actualización de SQLite
    Cuando se reconcilia al iniciar
    Entonces se verifica el destino previsto y no se publica ni registra un duplicado

  @V2-F6-01 @fisica
  Escenario: Compartir Android en frío y caliente
    Dados URI de ContentResolver con tamaño desconocido y permisos temporales
    Cuando se comparten uno o cien archivos
    Entonces aparece revisión con errores por elemento y no se envía sin acción del usuario

  @V2-F6-02 @fisica
  Escenario: Integración Windows y segunda instancia
    Dado un arrastre o Enviar a con Unicode, espacios, enlaces y directorios
    Cuando se activa LocalDrop abierta o cerrada
    Entonces existe una instancia operativa y una bandeja validada por elemento
    Y el canal rechaza usuarios ajenos y clientes remotos

  @V2-F7-01 @fisica
  Escenario: Candidato trazable
    Dado un candidato identificado por commit y hashes
    Cuando se ejecuta el recorrido integral y las mediciones repetidas
    Entonces se registran resultados reales, dispositivos, red y limitaciones
    Y merge y publicación requieren decisión humana
