import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

/// UI-safe failure. Never uses exception text, which may contain local paths.
class AppFailure implements Exception {
  const AppFailure(this.code, this.message);
  final String code;
  final String message;

  static AppFailure from(Object error) => switch (error) {
    AppFailure failure => failure,
    HandshakeException() => const AppFailure(
      'tls_identity',
      'No se pudo verificar el anfitrión. Comprueba el certificado y vuelve a emparejar.',
    ),
    SocketException() => const AppFailure(
      'network_unavailable',
      'Se perdió la conexión. Comprueba que ambos equipos estén en la misma red.',
    ),
    TimeoutException() => const AppFailure(
      'timeout',
      'Se agotó el tiempo de espera. Comprueba el estado del otro equipo.',
    ),
    FileSystemException e
        when e.osError?.errorCode == 28 || e.osError?.errorCode == 112 =>
      const AppFailure(
        'insufficient_storage',
        'No hay espacio suficiente en el disco. Libera almacenamiento e inténtalo de nuevo.',
      ),
    FileSystemException() => const AppFailure(
      'storage_unavailable',
      'No se pudo acceder al archivo. Comprueba el espacio y los permisos.',
    ),
    FormatException() || ArgumentError() => const AppFailure(
      'invalid_input',
      'Los datos no son válidos. Revisa el archivo o la conexión e inténtalo de nuevo.',
    ),
    PlatformException() || MissingPluginException() => const AppFailure(
      'platform_unavailable',
      'La función del sistema no está disponible. Revisa la configuración de la aplicación.',
    ),
    _ => const AppFailure(
      'operation_failed',
      'No se pudo completar la operación. Revisa la conexión y el estado de la transferencia.',
    ),
  };
}
