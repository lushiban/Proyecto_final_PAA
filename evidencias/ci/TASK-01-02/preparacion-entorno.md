# TASK-01-02 — Preparación del entorno reproducible

**Estado:** inspección preliminar del host y del esqueleto, 07/12/2026 en Ecuador. Diagnóstico integral, validación de licencias, dispositivos, pruebas y builds pendientes. Base `7a3684a0dc7d22ecaea260b0f6454b8c537aaf60` y rama `chore/ci-infrastructure`.

## Estado observado

| Área | Inventario de solo lectura | Falta comprobar |
| --- | --- | --- |
| Host | Windows x64 25H2, build 26200. Git 2.54.0.windows.1. | Registrar el entorno efectivo al ejecutar las verificaciones de plataforma. |
| Flutter y Dart | Comandos localizados en PATH. Caché Flutter 3.47.1 stable, revisión `6655482ec06e547f90abf8ae7590466f4415978d`, y Dart 3.13.1. Existe un `package_config.json` local. | Confirmar versiones efectivas con las herramientas y disponibilidad de la revisión exacta para los runners. La caché local no acredita un checkout nuevo. |
| Android | SDK detectado, plataformas 35, 36 y 37.0, build-tools 36.0.0, ADB, cmdline-tools y directorio de licencias. AGP 9.1.0, Kotlin 2.4.0 y wrapper Gradle 9.3.1 en el esqueleto. | Identificar JDK efectivo de Flutter y Gradle, licencias válidas y diagnóstico de Android. Java no apareció en PATH, pero Android Studio tiene JBR 25.0.2 x64. Su selección y compatibilidad no se han probado. |
| Windows | Visual Studio 18.7.11911.148 con componentes MSVC x86/x64 y CMake según `vswhere`, SDK Windows 10.0.26100.0 y CMake en PATH. | Validar el toolchain con Flutter, destino x64 y compilación. Comprobar los componentes de la imagen Windows elegida. |
| Aplicación | `Aplicacion/local_drop/` conserva el esqueleto, el test de widgets y `pubspec.lock`. Restricción del paquete Dart `^3.13.1`. El esqueleto hereda compileSdk/targetSdk 36 y minSdk 24 del Flutter local. | Probar el esqueleto y mantener trazado ARQ-14. El manifiesto del MVP deberá cumplir el mínimo ratificado API 29 y la plataforma Windows x64 en su tarea autorizada. |
| GitHub | `.github/workflows/` contiene `.gitkeep`. La consulta pública de G0 registró ausencia de protección clásica en `main` y no mostró rulesets. El push G0 dejó intacta la referencia remota de `main`. | Verificar settings efectivos con permiso en TASK-01-05. Aún faltan ejecuciones, checks verdes y artefactos. |

AGP 9.1 documenta Gradle mínimo 9.3.1 y JDK mínimo 17. Validar la combinación real antes de fijar herramientas del runner. Flutter para Windows requiere el toolchain C++ de Visual Studio. [Compatibilidad AGP](https://developer.android.com/build/releases/agp-9-1-0-release-notes) · [Entorno Flutter para Windows](https://docs.flutter.dev/platform-integration/windows/setup).

## Inicio de TASK-01-02

1. Confirmar que el árbol de aplicación sigue igual al de G0. Recopilar versión, diagnóstico y dispositivo o destino disponible, sin persistir rutas personales ni identificadores de dispositivos. Usar la caché existente y detenerse si hace falta descargar componentes o aceptar licencias.
2. Ejecutar análisis y el test del esqueleto con la resolución existente cuando el diagnóstico lo permita. Usar baseline limpio de aplicación y evidencia separada para la validación de un checkout nuevo.
3. Registrar los códigos de salida, toolchains efectivos, comandos y limitaciones. Comprobar Android y Windows por separado. Para compilar localmente o en runner, confirmar primero los prerrequisitos y autorizar cualquier descarga o licencia adicional.

```powershell
git diff --exit-code 7a3684a0dc7d22ecaea260b0f6454b8c537aaf60 -- Aplicacion/local_drop
Push-Location 'Aplicacion/local_drop'
try {
    flutter --no-version-check --version
    flutter --no-version-check doctor -v
    flutter --no-version-check devices
    flutter --no-version-check analyze --no-pub
    flutter --no-version-check test --no-pub
} finally {
    Pop-Location
}
```

Los comandos son la secuencia preparada para la verificación posterior. La inspección actual se basó en PATH, metadatos de instalación, `vswhere` y archivos de configuración versionados.

## Secuencia de CI

| Tarea | Alcance y evidencia |
| --- | --- |
| TASK-01-03 · Ubuntu | Workflow de PR con permisos mínimos `contents: read`, SDK reproducible y lockfile existente. Comprobar formato, análisis y test con cobertura. Conservar `coverage/lcov.info` cuando el test lo genere. Verificar un caso verde y un fallo controlado en un PR autorizado. |
| TASK-01-04 · Ubuntu y Windows | Añadir compilación APK en Ubuntu y build x64 en Windows. Para el primer curso de verificación, proponer artefactos de depuración sin credenciales de firma de distribución: APK y carpeta Windows completa con ejecutable, DLL y datos. Registrar commit, versiones, hashes, logs sanitizados y retención acordada. Revalidar en cada imagen. |
| TASK-01-05 · Revisión y protección | Cotejar settings y permisos tras autorización. Proponer PR obligatorio y checks reales con nombres únicos de Ubuntu y Windows, impedir force push y proteger `main`. El agente revisor independiente documenta observaciones y resultados sobre el diff; el usuario emite la aprobación humana. Si GitHub exige revisión de otra cuenta, confirmar quién es elegible antes de activar esa condición. |

Las familias Ubuntu y Windows están ratificadas. La imagen específica, la procedencia y fijación de acciones, y la resolución del lockfile se verifican antes de aprobar el workflow. En un runner efímero, proponer la resolución existente con `flutter pub get --enforce-lockfile` tras validar que la CLI la admite, seguida de análisis, test y build con `--no-pub`. Para ello se requiere permitir la descarga de las versiones ya bloqueadas; cualquier cambio de versión del lockfile requiere decisión aparte. El bootstrap de CI va por PR autorizado y con checks observables. La protección de `main` se configura después de acordar los checks reales. [Runners alojados](https://docs.github.com/en/actions/reference/runners/github-hosted-runners) · [Lockfile de Pub](https://dart.dev/tools/pub/cmd/pub-get#enforce-lockfile) · [Protección de ramas](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-protected-branches/about-protected-branches).

Las actuaciones pendientes con autorización específica incluyen instalar o actualizar herramientas, aceptar licencias, modificar dependencias, enviar commits y publicar la rama, abrir PR y cambiar reglas o permisos. Las verificaciones ordinarias del entorno con herramientas instaladas se mantienen dentro de INC-01 y de los permisos del entorno.
