# Errores reales durante TASK-01-02/03

**Fecha:** 07/12/2026 (Ecuador). **Alcance:** preparación local de CI. Este registro no atribuye ejecuciones a GitHub Actions.

## 1. Captura inicial vacía de stdout/stderr

- **Acción:** el agente ejecutó `flutter --no-version-check doctor -v`, `flutter analyze --no-pub` y `flutter test --no-pub` desde `Aplicacion/local_drop/` con un capturador PowerShell propio.
- **Error observado:** el capturador leyó una variable equivocada dentro del bucle y conservó archivos de salida vacíos, aunque anotó códigos de salida 0. Esos archivos no servían como prueba del contenido de doctor, análisis o test.
- **Detección:** la inspección de la captura mostró registros vacíos. El agente descartó esos registros como evidencia de contenido.
- **Corrección y verificación:** se corrigió la referencia de variable y se repitieron los tres comandos autorizados. La segunda ejecución conservó la salida: doctor `No issues found!`, análisis sin incidencias, y un smoke test ejecutado y aprobado. Los comandos y tiempos observados figuran en [TASK-01-02](../TASK-01-02/resultado-verificacion.md).
- **Límite:** no se reconstruye la salida de la primera ejecución. La segunda ejecución verifica la línea base local, no builds ni CI remota.

## 2. Opción Windows no admitida

- **Acción:** el primer borrador del paso Windows usaba `flutter build windows --target-platform windows-x64`.
- **Error observado:** `BuildWindowsCommand` de Flutter 3.47.1 no registra `--target-platform`; el comando propuesto habría sido rechazado.
- **Detección:** un agente distinto del autor revisó el borrador en solo lectura y contrastó la [implementación del comando](https://github.com/flutter/flutter/blob/6655482ec06e547f90abf8ae7590466f4415978d/packages/flutter_tools/lib/src/commands/build_windows.dart).
- **Corrección y verificación:** el autor eliminó la opción e incorporó la comprobación `RUNNER_ARCH=X64`. El revisor confirmó el cambio. El bloque PowerShell pasó validación sintáctica local, y el workflow propone `flutter --no-version-check build windows --debug --no-pub`.
- **Límite:** la compatibilidad funcional, compilación y artefacto Windows requieren la ejecución real de GitHub Actions. La revisión y el parser no los demuestran.

## 3. Comprobador local de PowerShell incompleto en la revisión final

- **Acción:** al validar el workflow tras fijar JDK 17, el agente escribió un script temporal que debía pasar los cuatro bloques Windows por `Parser.ParseInput`.
- **Error observado:** el script usó `[ref]$errors` sin inicializar esa variable. PowerShell emitió cuatro `InvalidOperation` y el script continuó hasta imprimir un resumen aparente de éxito. Ese primer resumen no acreditaba la sintaxis de los bloques Windows.
- **Detección:** el agente inspeccionó toda la salida del comando y observó los cuatro errores antes de aceptar el resumen.
- **Corrección y verificación:** inicializó `$tokens` y `$errors`, activó `$ErrorActionPreference = 'Stop'` y repitió el chequeo completo. El segundo comando terminó con código 0 y validó siete bloques Bash y cuatro PowerShell.
- **Límite:** el parser comprueba sintaxis local, no el entorno ni la semántica completa de GitHub Actions. La ejecución remota sigue pendiente.
