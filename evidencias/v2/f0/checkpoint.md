# F0 — punto de control

Fecha local: 14/12/2026. Base `70a9a2f3bbbfe85a11a9476d7665f387af694726`. Rama `codex/localdrop-v2-f0-base`. El titular autorizó F0–F7; merge/publicación no autorizados. Los commits se registran en el plan tras crearlos.

## Referencia observada

Flutter 3.47.1, revisión `6655482ec06e547f90abf8ae7590466f4415978d`; Dart 3.13.1. SDK de `C:/Users/eduta/Develop/flutter`. Valores efectivos en FlutterExtension.kt: minSdk 24, compile/targetSdk 36, NDK 28.2.13676358. AGP 9.1.0, Kotlin 2.4.0 y Java target 17 en Gradle. `release` usa signingConfigs.debug; no identidad de distribución facilitada. Lock SHA-256 `D02432BE0B8840C2A5120CBDCF38899CB9F573A048F76CBE0675DF3EACD587CE`, sin cambios de dependencias. No se instala software ni se modifican dispositivos/firewall.

Preexistentes sin seguimiento: `.claude/`, `historial-claude-final.txt`, `docs/plan-ejecucion-v2.md`. Los dos primeros se excluyen de commits. El plan es el archivo expresamente autorizado para implementación/seguimiento, por lo que se incorpora junto con copia literal de su versión propuesta. Instrucciones y SDD previos archivados en `docs/history/mvp-2026-12-14/`.

## Pruebas observadas

Sobre base, antes de editar comportamiento: `flutter --no-version-check analyze --no-pub`: sin incidencias (45.5 s); `flutter --no-version-check test --no-pub --reporter expanded`: 27/27 (5 s). Salida observada en sesión, no existía log persistido de esta ejecución.

RED: `test/https_security_test.dart`, 11 pasan y 4 fallan. [Salida](red.txt): cupo retenido tras recibo perdido y activeId sin limpiar tras expiración/cierre/cancelación. El caso nuevo de descarga confirmada pasa antes de la corrección.

GREEN: [suite completa](green.txt), 32/32 (9 s); [análisis](analysis.txt), sin incidencias. TLS real loopback con certificados efímeros generados por Dart; archivo pequeño transmitido y verificado en ambos sentidos. La expiración v1 durante upload rechaza publicación; se conserva ese contrato y la nueva semántica se implementará en F2. Cancelación antes de aceptar, parada del anfitrión y cambio de red lógico cubiertos. No son pruebas físicas ni caída forzada del proceso del sistema operativo.

## Corrección y revisión

LiteHost comprueba plazos periódicamente además de por petición, publica estado unconfirmed a los 60 s sin recibo, libera snapshot y registra historial. V1 no añade recibos tardíos ni recuperación (F2). La transición a verificar ocurre antes de cerrar la respuesta para evitar una carrera con un recibo rápido. LiteClient limpia activeId en finally y close marca cancelación. Las entradas HTTP siguen verificando credenciales y pin antes de datos; límites v1 sin cambios. Se revisó diff y diff --check.

## Continuación exacta

F1: introducir controladores reales de conexión/transferencia/historial, dependencias inyectadas, errores tipados y nuevas vistas. No habilitar F2–F6 antes de implementación/pruebas. Mantener pruebas existentes y añadir widgets a 360/839/840/1280 con texto 200 %. La rama puede apilar F1 sin merge automático. Pendientes físicos de F0 (cierre real/cambio de interfaz y Android↔Windows) se ejecutan en F7 sobre candidatos; no bloquean refactor de F1 respaldado por loopback.

A1/A2: regresión automatizada conservada; A3/A4: transferencia HTTPS loopback verificada, validación física del nuevo candidato pendiente. H1 histórico no concede merge v2. Licencia/distribución siguen decisión del titular.
