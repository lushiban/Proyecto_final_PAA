# F3 — punto de control, 15/12/2026

Rama `codex/localdrop-v2-f3-discovery`, base F2 `811fb08`. PR apilado sobre F2; no merge ni publicación. La autorización remota F0–F7 sigue vigente.

## Implementación y evidencia

- DNS-SD Windows nativo, IPv4/interfaz elegida, anuncio efímero con versión/capacidades; callbacks asíncronos con propiedad explícita de estructuras, cancelación y retirada. Se anuncia después de abrir HTTPS y se retira al detener o invalidar la red.
- NSD Android nativo, lista máxima 100, una resolución simultánea para compatibilidad Android 10, generaciones contra callbacks de redes anteriores y diagnóstico a diez segundos. No hay conexiones/secretos en este adaptador. Mínimo Android 29; target efectivo 36 conservado.
- Lista visible, selección sin confianza, borrado de certificado/confirmación anterior y verificación independiente por QR/manual. Permiso condicionado por SO/target antes del transporte; retorno de actividad revisa revocación. QR no omite permisos LAN.
- `red.txt`: RED inicial por clases aún ausentes (compilación, no conducta). `focal.txt`: 14 pruebas focales de descubrimiento + HTTPS/WSS pasaron. `green.txt`: **59/59** pruebas completas, incluyendo nuevas negativas. `analysis.txt`: sin incidencias.
- `build-windows.txt`: Windows debug compilado en 27,6 s con DNS-SD real enlazado. `build-android.txt`: APK debug compilado en 64,2 s con Kotlin NSD, warning existente de acceso nativo Java. Builds anteriores al ajuste Dart de espera SQLite; el candidato final se reconstruirá en F7. No se instaló ni ejecutó este APK en un teléfono.
- `regression-locked.txt`: primer cierre encontró un bloqueo SQLite al leer durante persistencia de recibo. `red-history.txt` lo reproduce bajo una transacción EXCLUSIVE real. La espera acotada de cinco segundos se aplica ahora a todas las conexiones, no solo al escritor; GREEN incluye esa prueba. F4 sustituirá las conexiones por un propietario de base único.

## Decisiones y revisión

- D3-01: resolver secuencial, por compatibilidad Android 10. Ante un callback nativo ausente se muestra degradación, conservando el cupo hasta su retorno; no acumular trabajo que ese SDK no permite cancelar.
- D3-02: target 36 no declara ni solicita ACCESS_LOCAL_NETWORK, conforme a documentación Android consultada. El guard para SO/target 37 está implementado; actualizar target exige declaración y prueba en ese SO. No se afirma validación física de un target futuro.
- D3-03: corregir lectura SQLite bloqueada como regresión previa a F4. El fallo se conservó y reprodujo, no se ocultó con repetición de pruebas.
- Windows retiro fallido sigue visible; la UI no afirma que un anuncio se retiró si la API falló. Se preservan los datos de transferencia. Revisión incluyó límites, identidad, callbacks tardíos, salida de actividad y ausencia de secretos en TXT.

## Pendientes y continuación exacta

- Pendiente hardware: descubrimiento 19/20 ≤10 s, dos anfitriones/nombres iguales, hotspot, multicast bloqueado, revocación/retorno desde Ajustes y cambio físico de red. Compilación y pruebas de canales no los acreditan.
- Guía de firewall sin cambios reales: `docs/descubrimiento-v2.md`. No se instaló software, modificó firewall ni solicitó permiso global.
- F2: PR #13, commits `bf08b2f`, `38ae21e`, `811fb08`. El run inicial 49578763487 falló dos goldens Windows sobre Ubuntu; corregido el lugar de comparación en CI y probado localmente 2/2. El run 49581472876 seguía pendiente al escribir este punto; consultar antes de afirmar CI verde.
- Siguiente: F4. Leer plan y contrato de persistencia, escribir RED de migración/preservación, único propietario SQLite, interrupción al reiniciar, limpieza por registros y presupuesto. Después implementar credenciales AES-GCM/Keystore y DPAPI. No habilitar bloques/grandes/recuperación en el anuncio hasta que F5 esté verificado.

### Seguimiento CI y corrección de contención

PR #14, commit 7a12b11. CI F2 terminó con ambos checks PASS en 811fb08. En F3, Ubuntu volvió a reproducir SQLITE_BUSY en el control EXCLUSIVE pese a busy_timeout (58/59); `ci-failed.txt` conserva el resultado. Se preparó localmente un reintento asíncrono de la operación completa/rollback, limitado a cinco segundos y códigos BUSY/LOCKED; no se relaja la aserción. `green-history-retry.txt`: 12/12 pruebas de historial y HTTPS/WSS. La causa específica de la diferencia de SQLite entre SO no se afirma demostrada. El commit/push de la corrección no se ejecutó por fallo de revisión automática debido a límite de uso. F4 todavía debe trasladar esta política al propietario único. Estado transitorio exacto y archivos a preservar: [informe de continuidad](../../../docs/estado-implementacion-v2.md).
