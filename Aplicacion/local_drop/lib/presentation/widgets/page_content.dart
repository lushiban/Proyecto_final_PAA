import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../domain/app_failure.dart';
import '../../infrastructure/connection_diagnostics.dart';

String fileSize(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KiB';
  if (bytes < 1024 * 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MiB';
  }
  return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GiB';
}

String stateLabel(String value) => switch (value) {
  'pending' => 'Esperando aceptación',
  'accepted' => 'Aceptada',
  'transferring' => 'En curso',
  'paused' => 'Pausada',
  'verifying' => 'Verificando',
  'completed' => 'Completada',
  'rejected' => 'Rechazada',
  'expired' => 'Caducada',
  'cancelled' => 'Cancelada',
  'failed' => 'Fallida',
  'interrupted' => 'Interrumpida',
  'unconfirmed' || 'confirmationPending' => 'Confirmación pendiente',
  _ => 'Estado pendiente de consultar',
};

Future<void> userAction(
  BuildContext context,
  Future<void> Function() action,
) async {
  try {
    await action();
  } catch (error) {
    final failure = AppFailure.from(error);
    ConnectionDiagnostics.shared.record(
      component: 'UI',
      operation: 'user_action_error',
      code: failure.code,
      detail: 'type=${error.runtimeType}',
    );
    if (kDebugMode && Platform.isAndroid) {
      debugPrint(
        '[LocalDropError] type=${error.runtimeType} code=${failure.code}',
      );
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(failure.message),
        duration: const Duration(seconds: 8),
        action: SnackBarAction(label: 'Cerrar', onPressed: () {}),
      ),
    );
  }
}

class PageContent extends StatelessWidget {
  const PageContent({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
  });
  final String title;
  final String subtitle;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 1000),
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.headlineMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(subtitle),
          const SizedBox(height: 24),
          ...children,
        ],
      ),
    ),
  );
}

class SectionCard extends StatelessWidget {
  const SectionCard({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            children[i],
          ],
        ],
      ),
    ),
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
  });
  final IconData icon;
  final String title;
  final String message;
  @override
  Widget build(BuildContext context) => SectionCard(
    children: [
      Icon(icon, size: 40, color: Theme.of(context).colorScheme.primary),
      Text(
        title,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.titleLarge,
      ),
      Text(message, textAlign: TextAlign.center),
    ],
  );
}
