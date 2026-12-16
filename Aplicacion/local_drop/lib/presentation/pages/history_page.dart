import 'package:flutter/material.dart';

import '../controllers/history_controller.dart';
import '../widgets/page_content.dart';

class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key, required this.controller});
  final HistoryController controller;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => PageContent(
      title: 'Historial',
      subtitle: 'Resultados guardados en este dispositivo.',
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: controller.loading ? null : controller.reload,
            icon: const Icon(Icons.refresh),
            label: const Text('Actualizar'),
          ),
        ),
        const SizedBox(height: 16),
        if (controller.loading) const LinearProgressIndicator(),
        if (controller.failure != null) Text(controller.failure!.message),
        if (!controller.loading && controller.records.isEmpty)
          const EmptyState(
            icon: Icons.history_rounded,
            title: 'Tu historial empieza aquí',
            message: 'Las transferencias aparecerán con su resultado y las acciones disponibles.',
          ),
        for (final row in controller.records)
          SectionCard(
            children: [
              Text(row.name, style: Theme.of(context).textTheme.titleLarge),
              Text('${stateLabel(row.status)} · ${fileSize(row.size)}'),
              Text(
                row.direction == 'androidToWindows'
                    ? 'Android → Windows'
                    : 'Windows → Android',
              ),
              Text(row.finishedAt.toLocal().toString().split('.').first),
              if (row.localPath != null) ...[
                OutlinedButton.icon(
                  onPressed: () => userAction(context, () async {
                    final saved = await controller.export(row);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            saved ? 'Copia exportada' : 'Exportación cancelada',
                          ),
                        ),
                      );
                    }
                  }),
                  icon: const Icon(Icons.save_alt),
                  label: const Text('Exportar copia'),
                ),
                if (controller.canShowInExplorer)
                  OutlinedButton.icon(
                    onPressed: () => userAction(
                      context,
                      () => controller.showInExplorer(row),
                    ),
                    icon: const Icon(Icons.folder_open),
                    label: const Text('Mostrar en el Explorador'),
                  ),
              ],
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: const Text('Ver detalles'),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SelectableText('SHA-256: ${row.sha256}'),
                  Text(
                    'Duración total: ${row.finishedAt.difference(row.startedAt).inMilliseconds} ms',
                  ),
                  if (row.averageBytesPerSecond case final rate?)
                    Text('Media de operación: ${fileSize(rate.round())}/s'),
                  if (row.localPath != null)
                    SelectableText('Ubicación local: ${row.localPath}'),
                  if (row.error != null)
                    const Text(
                      'La confirmación no se completó. Comprueba el resultado en ambos equipos.',
                    ),
                ],
              ),
            ],
          ),
      ],
    ),
  );
}
