# Descubrimiento LAN v2

Windows registra `_localdrop._tcp.local` mediante `DnsServiceRegister` después de iniciar HTTPS. Se vincula a la interfaz IPv4 elegida. El identificador del anuncio cambia en cada inicio y no publica el identificador de instalación; como destino SRV usa el nombre mDNS local del equipo (`<equipo>.local`, con respaldo local sintético si no se obtiene) para que Windows resuelva el registro IPv4 correspondiente. TXT contiene `v=2`, `id`, `name` y las capacidades realmente implementadas (`content50,events,receipts,chunks2,recovery,queue100`, validadas contra lista blanca). Nunca contiene el token, una clave privada ni una credencial de recuperación.

Android usa `NsdManager`, normaliza el tipo de servicio, filtra IPv4 LAN válida y valida tamaño, versión y campos. Conserva como máximo cien servicios. El resolver es secuencial (uno, dentro del máximo de cuatro) para funcionar también en Android 10. En API 34+ utiliza `registerServiceInfoCallback` para tolerar respuestas dual-stack (`AAAA` antes de `A`) sin descartar prematuramente el servicio; en API 29–33 usa `resolveService` limpiando `queued` ante cualquier resolución inválida para permitir redescubrimientos posteriores. `NetworkCallback` ignora el aviso redundante de red inicial para evitar reinicios espurios al arrancar. Si una resolución excede diez segundos, se detiene el anuncio resuelto o cambia la búsqueda, el adaptador invalida los callbacks pendientes por token de resolución, cancela la resolución activa en API 34+ (`unregisterServiceInfoCallback` / `stopServiceResolution`) y libera el cupo para no bloquear búsquedas posteriores; si la cola queda vacía sin anfitriones conocidos tras agotar los diez segundos, notifica descubrimiento no disponible. Las respuestas de una red anterior se descartan por generación.

Los resultados aparecen como **identidad sin verificar**. Seleccionarlos rellena dirección y puerto y borra cualquier confianza manual anterior; exige QR o certificado público y comprobación independiente de huella. El QR verificado determina la conexión aunque difiera del anuncio. El descubrimiento no abre el transporte de transferencia.

Al detener el anfitrión se retira el anuncio. Un cambio de interfaz/perfil retira el anuncio e invalida el QR, pero no cancela silenciosamente una transferencia activa. Debe reiniciarse el anfitrión cuando el usuario lo decida. El adaptador Windows conserva las estructuras y callbacks asíncronos hasta completar registro/cancelación/retirada; no bloquea el hilo gráfico esperando DNS.

## Permisos y alternativas

El candidato apunta a SDK 36, con mínimo Android 10/API 29. Usa INTERNET, ACCESS_NETWORK_STATE y el permiso de cámara existente. Para target ≤36 no se declara ni solicita ACCESS_LOCAL_NETWORK. El adaptador comprueba SO y target antes de pedir este permiso y revisa revocación al regresar a la actividad. Si se actualiza a target 37, debe añadirse la declaración al manifiesto y verificarse el flujo en ese sistema antes de distribuir. No se afirma haber ejecutado Android 17 físico. [Reglas oficiales Android](https://developer.android.com/privacy-and-security/local-network-permission).

Si multicast no está disponible, QR y conexión manual siguen disponibles; necesitan conectividad LAN autorizada. Un permiso LAN denegado impide crear el cliente incluso con QR. El usuario puede volver a Ajustes y repetir la búsqueda; la actividad revisa el permiso al volver.

## Firewall y red

No se han modificado reglas del equipo. Mantener activado Windows Defender Firewall. Para una red privada de confianza, una regla autorizada de entrada debe limitarse al ejecutable candidato, TCP y su puerto HTTPS configurado (45455 por defecto), perfil Privado y subred local. No abrir el perfil Público ni todos los programas/puertos. Si Windows solicita acceso para el ejecutable, revisar el perfil antes de concederlo.

El anuncio usa el servicio DNS del sistema y mDNS UDP 5353. Si la política local bloquea ese tráfico, revisar las reglas de descubrimiento/mDNS del sistema con el administrador, limitadas al perfil privado y subred local; no crear una apertura global para solucionar el síntoma. El router también debe permitir multicast y comunicación entre clientes; una red de invitados con aislamiento puede impedir incluso QR/manual. Una VPN puede seleccionar otra interfaz; escoger explícitamente la IPv4 LAN.

Las reglas deben seguir el mínimo alcance y evitar conflictos con reglas de bloqueo, según la [guía de Windows Firewall](https://learn.microsoft.com/en-us/windows/security/operating-system-security/network-security/windows-firewall/rules). Estas son instrucciones de diagnóstico, no evidencia de cambios de firewall ni pruebas de red física.

## Verificación pendiente de hardware

Registrar dos anfitriones con igual nombre, aparición/desaparición, cambio de red, hotspot, multicast bloqueado, permiso denegado/revocado/retorno de Ajustes y veinte intentos en la red de referencia (al menos diecinueve ≤10 s). Las pruebas de canales y los builds no sustituyen esa medición.
