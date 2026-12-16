import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

import '../infrastructure/database_worker.dart';
import '../protocol/v2/protocol_error.dart';

/// UI-safe failure. Never uses exception text, which may contain local paths.
class AppFailure implements Exception {
  const AppFailure(this.code, this.message);
  final String code;
  final String message;

  static AppFailure _fromProtocol(ProtocolError error) {
    if (error.status == 401) {
      if (error.code == 'session_expired') {
        return const AppFailure(
          'session_expired',
          'La sesión caducó o fue revocada. Genera un nuevo QR en Windows y vuelve a emparejar.',
        );
      }
      return const AppFailure(
        'unauthorized',
        'El código de emparejamiento o la sesión no es válido, caducó o ya fue utilizado. Genera un nuevo QR en Windows.',
      );
    }
    if (error.status == 409) {
      return switch (error.code) {
        'busy' => const AppFailure(
          'busy',
          'El anfitrión ya está ocupado con otro dispositivo o una transferencia activa.',
        ),
        'tls_identity' => const AppFailure(
          'tls_identity',
          'La identidad TLS del anfitrión cambió. Vuelve a emparejar con el QR actual.',
        ),
        'manifest_conflict' || 'idempotency_conflict' => const AppFailure(
          'conflict',
          'Los datos de la operación no coinciden con el registro del anfitrión.',
        ),
        _ => const AppFailure(
          'invalid_state',
          'El estado actual de la conexión o transferencia no permite esta acción.',
        ),
      };
    }
    if (error.status == 410) {
      return const AppFailure(
        'operation_expired',
        'La operación anterior caducó o fue cancelada y ya no puede reanudarse.',
      );
    }
    if (error.status == 413) {
      return const AppFailure(
        'too_large',
        'El archivo o solicitud supera el tamaño máximo permitido.',
      );
    }
    if (error.status == 422) {
      return const AppFailure(
        'integrity_mismatch',
        'La verificación de integridad SHA-256 falló. Intenta enviar el archivo de nuevo.',
      );
    }
    if (error.status == 426) {
      return const AppFailure(
        'version_unsupported',
        'Las versiones de LocalDrop en Windows y Android no son compatibles. Actualiza ambas aplicaciones.',
      );
    }
    if (error.status == 429) {
      return const AppFailure(
        'capacity',
        'El anfitrión alcanzó su límite temporal de operaciones. Reinicia el anfitrión en Windows.',
      );
    }
    if (error.status == 503) {
      return switch (error.code) {
        'network_changed' => const AppFailure(
          'network_changed',
          'La red del anfitrión cambió. Revisa la interfaz y reinicia el anfitrión en Windows.',
        ),
        'events_unavailable' => const AppFailure(
          'events_unavailable',
          'No se pudo abrir el canal de eventos WebSocket con el anfitrión.',
        ),
        _ => const AppFailure(
          'unavailable',
          'El anfitrión no está disponible temporalmente. Inténtalo de nuevo.',
        ),
      };
    }
    if (error.status == 507) {
      return const AppFailure(
        'insufficient_storage',
        'No hay espacio suficiente en el disco del otro equipo.',
      );
    }
    return const AppFailure(
      'protocol_error',
      'El anfitrión rechazó la solicitud. Comprueba la conexión y vuelve a intentarlo.',
    );
  }

  static AppFailure from(Object error) => switch (error) {
    AppFailure failure => failure,
    ProtocolError protocol => _fromProtocol(protocol),
    HandshakeException() || TlsException() => const AppFailure(
      'tls_identity',
      'No se pudo verificar la identidad TLS del anfitrión. Comprueba el certificado o escanea un QR vigente.',
    ),
    WebSocketException() => const AppFailure(
      'websocket_failed',
      'No se pudo establecer el canal de eventos en tiempo real (WebSocket) con el anfitrión.',
    ),
    HttpException() => const AppFailure(
      'http_failed',
      'La respuesta HTTPS del anfitrión se interrumpió o no es válida.',
    ),
    SocketException() => const AppFailure(
      'network_unavailable',
      'No se pudo conectar por red local. Comprueba que ambos equipos estén en la misma Wi-Fi y que el firewall permita LocalDrop.',
    ),
    TimeoutException() => const AppFailure(
      'timeout',
      'Se agotó el tiempo de espera al comunicar con el otro equipo.',
    ),
    FileSystemException e
        when e.osError?.errorCode == 28 || e.osError?.errorCode == 112 =>
      const AppFailure(
        'insufficient_storage',
        'No hay espacio suficiente en el disco. Libera almacenamiento e inténtalo de nuevo.',
      ),
    FileSystemException() || DatabaseFailure() => const AppFailure(
      'storage_unavailable',
      'No se pudo acceder al almacenamiento local. Comprueba el espacio y los permisos.',
    ),
    FormatException() || ArgumentError() => const AppFailure(
      'invalid_input',
      'Los datos no son válidos. Revisa el código QR, el archivo o la conexión e inténtalo de nuevo.',
    ),
    PlatformException() || MissingPluginException() => const AppFailure(
      'platform_unavailable',
      'La función del sistema no está disponible. Revisa la configuración y los permisos de la aplicación.',
    ),
    _ => const AppFailure(
      'operation_failed',
      'No se pudo completar la operación. Revisa la conexión y el estado de la transferencia.',
    ),
  };
}
