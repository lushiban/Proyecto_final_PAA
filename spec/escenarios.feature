# Escenarios esperados del MVP v2.0; no prueban ejecución.
Característica: Transferencia individual LocalDrop sobre HTTPS en LAN
  Como usuario Android o Windows
  Quiero intercambiar un archivo con consentimiento e integridad
  Para conocer el resultado local sin atribuir éxito no confirmado

  @L-AC-02 @L-RF-03
  Escenario: Certificado inesperado impide enviar metadatos
    Dado que Android tiene una referencia pública obtenida fuera de banda
    Cuando se conecta a un anfitrión con un certificado distinto
    Entonces se rechaza la conexión antes de enviar token o metadatos del archivo

  @L-AC-02 @L-RF-04
  Escenario: Token ausente o vencido no autoriza la sesión
    Dado un anfitrión HTTPS con token temporal
    Cuando Android solicita una operación sin token válido
    Entonces el anfitrión no revela ni acepta metadatos de transferencia

  @L-AC-03 @L-RF-07
  Escenario: Oferta pendiente no permite contenido
    Dado una oferta autenticada pendiente en Windows
    Cuando Android intenta cargar contenido antes de la aceptación
    Entonces el anfitrión rechaza la carga y no publica archivo

  @L-AC-04 @L-RF-08
  Escenario: Android envía archivo íntegro a Windows
    Dado una sesión HTTPS verificada y una oferta de archivo aceptada en Windows
    Cuando Android transmite el archivo mediante stream
    Entonces Windows verifica tamaño y SHA-256 antes de guardar sin sobrescribir
    Y ambos registran el resultado local conocido en SQLite

  @L-AC-05 @L-RF-09
  Escenario: Windows ofrece y Android descarga
    Dado una oferta autenticada de Windows
    Cuando Android acepta y descarga mediante HTTPS
    Entonces Android verifica y guarda en destino autorizado
    Y Windows solo registra éxito remoto tras recibir el recibo válido

  @L-AC-06 @L-RF-06
  Esquema del escenario: Se respeta el límite de archivo
    Dado un archivo regular de <bytes> bytes
    Cuando se prepara una oferta
    Entonces la oferta queda <resultado>
    Ejemplos:
      | bytes    | resultado  |
      | 0        | permitida  |
      | 52428800 | permitida  |
      | 52428801 | rechazada |

  @L-AC-07 @L-AC-08 @L-RF-11
  Escenario: Contenido o nombre malicioso no se publica
    Dado una oferta aceptada
    Cuando el contenido no coincide con tamaño o SHA-256 o el nombre es inseguro
    Entonces ningún archivo inválido se publica ni sobrescribe

  @L-AC-09 @L-RF-07
  Escenario: Dos ofertas simultáneas
    Dado un anfitrión sin operación
    Cuando llegan dos ofertas autorizadas a la vez
    Entonces solo una reserva el turno y la otra recibe ocupado

  @L-AC-10 @L-RF-12
  Escenario: Interrupción antes de confirmar
    Dado una transferencia activa
    Cuando se pierde la conexión o se cancela
    Entonces no se declara éxito y se liberan recursos
    Y el nuevo intento requiere una oferta y consentimiento nuevos

  @L-AC-01 @L-RF-13
  Escenario: Historial local sobrevive al reinicio
    Dado una transferencia con resultado local registrado
    Cuando la aplicación se reinicia
    Entonces el historial conserva el resultado sin guardar tokens ni claves
