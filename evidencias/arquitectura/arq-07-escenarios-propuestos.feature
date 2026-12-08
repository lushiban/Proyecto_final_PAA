# language: en
# Propuesta separada. Su incorporación al BDD vigente requiere aprobación.
# Relojes, permisos, lotes y archivos sintéticos. D1 y D2 son días consecutivos en UTC.
# El intervalo de 30 s de los ejemplos es un fixture candidato, sin cota de exactitud.

@propuesta_arq07
Feature: Evidencia temporal y vencimiento local de LocalDrop

  @ARQ07-01 @RF-25 @RF-27 @RN-16 @AC-21
  Scenario: Conservar 24 horas exactas para una suspensión registrada
    Given un lote sintético autorizado con actividad durable el D1 a las 09:59:30 UTC
    When el usuario pausa y la suspensión efectiva queda registrada el D1 a las 10:00:00 UTC
    Then el vencimiento exacto es el D2 a las 10:00:00 UTC
    And una continuación que llega exactamente al límite se rechaza
    And se limpia el parcial propio y se conservan los archivos ya confirmados

  @ARQ07-02 @RF-27 @RN-16 @AC-21 @excepcion_estimacion
  Scenario: Inferir suspensión tras un cierre abrupto entre dos oportunidades de heartbeat
    Given una operación autorizada con actividad válida persistida el D1 a las 10:00:30 UTC
    And la siguiente oportunidad de heartbeat está programada para las 10:01:00 UTC
    When el proceso muere a las 10:00:46 UTC sin registrar la suspensión
    And se reabre con un reloj local fiable
    Then el vencimiento estimado es el D2 a las 10:00:30 UTC
    And se conserva el motivo de cierre abrupto sin afirmar que la hora real de cierre era las 10:00:30 UTC

  @ARQ07-03 @RF-26 @RF-27 @RNF-10 @AC-19 @excepcion_estimacion
  Scenario: Recuperar usando la evidencia temporal de un checkpoint durable
    Given un lote autorizado con último heartbeat durable a las 10:00:00 UTC del D1
    And un checkpoint de 2 MiB persistido a las 10:00:20 UTC del D1 con evidencia temporal válida de la misma generación
    When el proceso se cierra sin instante registrado y después hay una solicitud manual antes de vencer
    And ambos extremos validan sus propios contextos y se obtiene autorización nueva
    Then el receptor verifica los 2 MiB y reconcilia a partir de ese offset
    And su vencimiento estimado antes del inicio efectivo se calcula desde las 10:00:20 UTC del D1

  @ARQ07-04 @RF-27 @RNF-10 @RNF-14 @AC-21 @excepcion_estimacion
  Scenario: Conservar la última evidencia confirmada si falla un heartbeat
    Given evidencia de actividad válida confirmada el D1 a las 10:00:00 UTC
    When falla la transacción del heartbeat de las 10:00:30 UTC
    And el proceso muere sin confirmar otra muestra ni registrar suspensión
    Then tras reabrir con hora fiable se calcula un vencimiento estimado el D2 a las 10:00:00 UTC
    And el heartbeat fallido carece de efecto sobre el vencimiento y el offset

  @ARQ07-05 @RF-26 @RF-27 @RNF-10 @AC-19 @excepcion_estimacion
  Scenario: Recuperar una aceptación durable anterior al primer bloque
    Given una aceptación inicial durable en el receptor el D1 a las 10:00:00 UTC y comunicada al emisor
    When el receptor muere sin registrar suspensión y sin haber recibido el primer bloque
    And el emisor solicita manualmente continuar con vigencia comprobable en ambos equipos
    Then el receptor conserva offset cero y obtiene un consentimiento nuevo antes de admitir el primer bloque
    And calcula el vencimiento estimado desde la evidencia inicial de aceptación si sigue siendo la última evidencia fiable

  @ARQ07-06 @RF-27 @RN-16 @RNF-10 @AC-21
  Scenario: Reabrir sin renovar el vencimiento persistido
    Given una suspensión registrada el D1 a las 10:00:00 UTC y vigente hasta el D2 a las 10:00:00 UTC
    When se reabre la aplicación el D2 a las 09:00:00 UTC con un reloj local fiable
    Then el vencimiento sigue siendo el D2 a las 10:00:00 UTC
    And no se inicia ningún envío automáticamente

  @ARQ07-07 @RF-24 @RF-26 @RN-16 @AC-21 @AC-22
  Scenario: Mantener el vencimiento mientras la continuación espera en FIFO
    Given una continuación manual encolada detrás de otro lote que mantiene ocupado el turno
    And el contexto vence el D2 a las 10:00:00 UTC
    When la continuación toma su turno el D2 a las 10:01:00 UTC
    Then el vencimiento original se mantiene y se rechaza la continuación vencida
    And se libera el turno sin transmitir contenido ni reordenar los lotes siguientes

  @ARQ07-08 @RF-26 @RF-27 @RN-16 @FL-08 @AC-21
  Scenario: Mantener el vencimiento cuando una autorización nueva no llega a reanudación efectiva
    Given un lote suspendido cuyo vencimiento persistido es el D2 a las 10:00:00 UTC
    When se establece un canal nuevo y el receptor consiente la continuación
    And se pierde el canal antes de que exista evidencia durable de trabajo efectivo de la generación nueva
    Then el contexto conserva su vencimiento anterior mientras siga vigente
    And cualquier nuevo intento requiere acción manual y autorización nueva

  @ARQ07-09 @RF-27 @RN-16 @RNF-10 @AC-21
  Scenario: Descartar un heartbeat tardío de una generación anterior
    Given un lote suspendido con vencimiento persistido para la generación 8
    When llega tarde al adaptador transaccional un heartbeat de la generación 7 del mismo lote
    Then la muestra se rechaza sin cambiar evidencia temporal, estado ni vencimiento
    And la generación 7 carece de permiso para transmitir o reanudar

  @ARQ07-10 @RF-26 @RN-16 @RNF-06 @AC-21
  Scenario: Detectar el vencimiento pese a un retroceso civil en el mismo arranque
    Given una suspensión registrada y un reloj monotónico local comparable del mismo arranque
    When el reloj civil retrocede dos horas
    And el reloj monotónico de prueba acredita 24 horas transcurridas desde la suspensión
    Then se mantiene el vencimiento persistido y el lote queda expirado
    And se rechaza la continuación y se limpia su parcial propio sin borrar confirmados

  @ARQ07-11 @RF-26 @RF-27 @RN-16 @RNF-14 @AC-21 @AC-22 @excepcion_retencion
  Scenario: Bloquear tras reiniciar el dispositivo sin una referencia temporal comparable
    Given un contexto con prefijo local validado y vencimiento persistido
    When se reinicia el dispositivo con otra época monotónica y sin continuidad civil fiable
    Then se bloquea la continuación y se informa de la vigencia indeterminada
    And se conserva el vencimiento y se retiene solo el parcial válido propio bajo las cuotas vigentes
    And al cancelar explícitamente se limpia ese parcial y se conservan los archivos confirmados

  @ARQ07-12 @RF-26 @RF-27 @RN-16 @FL-08 @AC-21
  Scenario: Comprobar contextos propios con relojes distintos en los dos extremos
    Given un emisor con contexto local vigente y un receptor cuyo contexto local ya expiró
    And los relojes civiles sintéticos de ambos pares muestran horas diferentes
    When el emisor solicita manualmente continuar el mismo lote
    Then el receptor rechaza la continuación antes de transmitir contenido
    And ninguna fecha remota modifica un vencimiento local

  @ARQ07-13 @RF-25 @RF-26 @RF-27 @RN-16 @AC-21
  Scenario: Abrir otro plazo tras acreditar reanudación efectiva y suspender de nuevo
    Given un lote suspendido el D1 a las 10:00:00 UTC con vencimiento el D2 a la misma hora
    When se reanuda manualmente con nuevo consentimiento y se acredita progreso durable de la nueva generación
    And la nueva suspensión efectiva queda registrada el D1 a las 13:00:00 UTC
    Then el vencimiento exacto pasa a ser el D2 a las 13:00:00 UTC
    And se conserva la evidencia local del inicio efectivo y de la nueva suspensión

  @ARQ07-14 @RF-27 @RNF-09 @RN-16 @AC-21 @excepcion_estimacion
  Scenario: Informar al usuario de que el vencimiento es estimado
    Given un lote suspendido por cierre abrupto y un vencimiento estimado comprobable mediante evidencia local
    When el usuario abre el detalle del lote
    Then ve el vencimiento marcado como estimado
    And se informa en texto de que el tiempo disponible puede ser menor que 24 horas desde el cierre real
