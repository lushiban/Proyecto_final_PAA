import 'package:flutter/material.dart';

import '../../domain/transfer.dart';
import '../../infrastructure/v2_client.dart';
import '../controllers/transfer_controller.dart';
import '../widgets/page_content.dart';

class TransfersPage extends StatelessWidget {
  const TransfersPage({super.key, required this.controller});
  final TransferController controller;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final c = controller;
      final metadata = c.connection.hostMetadata;
      final state = c.connection.hostState;
      final incoming = c.remoteOffer;
      return PageContent(
        title: 'Transferencias',
        subtitle: 'Tú decides qué enviar y qué guardar.',
        children: [
          SectionCard(
            children: [
              Semantics(liveRegion: true, child: Text(c.status)),
              if (c.preparing) ...[
                const LinearProgressIndicator(
                  semanticsLabel: 'Preparando archivo',
                ),
                if (c.prepareProgressBytes > 0)
                  Text('Preparados: ${fileSize(c.prepareProgressBytes)}'),
              ],
              OutlinedButton.icon(
                onPressed: c.occupied
                    ? null
                    : () => userAction(context, c.pickSource),
                icon: const Icon(Icons.add_rounded),
                label: Text(
                  c.connection.compatibilityMode
                      ? 'Elegir un archivo (0–50 MiB)'
                      : 'Elegir un archivo (hasta 10 GiB)',
                ),
              ),
              OutlinedButton.icon(
                onPressed: c.occupied
                    ? null
                    : () => userAction(context, c.pickMultipleToQueue),
                icon: const Icon(Icons.playlist_add_rounded),
                label: const Text('Añadir varios a la cola (máx. 100)'),
              ),
              if (c.connection.isWindows)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Integrar en Enviar a de Windows'),
                  subtitle: const Text(
                    'Permite enviar archivos desde el Explorador sin ejecutar comandos ni borrar datos al retirar.',
                  ),
                  value: c.sendToRegistered,
                  onChanged: (value) =>
                      userAction(context, () => c.toggleSendTo(value)),
                ),
            ],
          ),
          if (c.interruptedShareImport)
            SectionCard(
              children: [
                const Text(
                  'Una importación anterior se interrumpió antes de completarse. Vuelve a compartir el elemento si falta en la cola.',
                ),
                TextButton(
                  onPressed: c.dismissInterruptedImportNotice,
                  child: const Text('Entendido'),
                ),
              ],
            ),
          if (c.queueItems.isNotEmpty)
            SectionCard(
              children: [
                Text(
                  'Cola de envíos (${c.queueItems.length}/100)',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const Text(
                  'Ningún archivo se envía automáticamente. Se prepara y ofrece uno a la vez.',
                ),
                if (c.queueNeedsConfirmation) ...[
                  const Text(
                    'La aplicación se reinició con elementos pendientes. Confirma si deseas continuar con esta cola.',
                  ),
                  FilledButton(
                    onPressed: () =>
                        userAction(context, c.confirmQueueContinuation),
                    child: const Text('Confirmar continuación de cola'),
                  ),
                ] else if (!c.hasPrepared && !c.occupied)
                  FilledButton.icon(
                    onPressed: () =>
                        userAction(context, c.prepareNextFromQueue),
                    icon: const Icon(Icons.playlist_play_rounded),
                    label: const Text('Preparar siguiente para revisar'),
                  ),
                for (var i = 0; i < c.queueItems.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          '${i + 1}. ${c.queueItems[i].displayName}'
                          '${c.queueItems[i].size != null ? ' · ${fileSize(c.queueItems[i].size!)}' : ''}',
                        ),
                        if (c.queueItems[i].error != null)
                          Text(
                            c.queueItems[i].error!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          children: [
                            if (i > 0)
                              IconButton(
                                tooltip: 'Subir en la cola',
                                onPressed: () => userAction(
                                  context,
                                  () => c.moveQueueItem(i, i - 1),
                                ),
                                icon: const Icon(Icons.arrow_upward),
                              ),
                            if (i + 1 < c.queueItems.length)
                              IconButton(
                                tooltip: 'Bajar en la cola',
                                onPressed: () => userAction(
                                  context,
                                  () => c.moveQueueItem(i, i + 1),
                                ),
                                icon: const Icon(Icons.arrow_downward),
                              ),
                            IconButton(
                              tooltip: 'Quitar de la cola',
                              onPressed: () => userAction(
                                context,
                                () => c.removeQueueItem(c.queueItems[i].id),
                              ),
                              icon: const Icon(Icons.delete_outline),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          if (c.preparedMetadata case final preparedMeta?)
            SectionCard(
              children: [
                Text(
                  'Revisar envío',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Text(
                  preparedMeta.name,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(fileSize(preparedMeta.size)),
                Text(
                  c.connection.isWindows
                      ? 'Destino: Android conectado'
                      : 'Destino: anfitrión Windows',
                ),
                const Text(
                  'El otro equipo debe aceptar este archivo antes de recibir su contenido.',
                ),
                FilledButton.icon(
                  onPressed:
                      c.occupied ||
                          (c.connection.isWindows
                              ? !c.connection.canOffer
                              : !c.connection.connected)
                      ? null
                      : () => userAction(
                          context,
                          c.connection.isWindows ? c.offerDownload : c.send,
                        ),
                  icon: const Icon(Icons.send_rounded),
                  label: const Text('Ofrecer archivo'),
                ),
                TextButton(
                  onPressed: c.occupied
                      ? null
                      : () => userAction(context, c.discard),
                  child: const Text('Quitar selección'),
                ),
              ],
            ),
          if (c.connection.isWindows && metadata != null)
            SectionCard(
              children: [
                Text(
                  stateLabel(state!.name),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Text(metadata.name),
                Text(fileSize(metadata.size)),
                if (c.connection.hostDirection ==
                    TransferDirection.androidToWindows) ...[
                  Text(
                    'Origen: ${c.connection.peerName ?? 'cliente Android emparejado'}',
                  ),
                  const Text(
                    'Destino: almacenamiento privado de LocalDrop en este equipo',
                  ),
                  if (state == TransferState.pending &&
                      c.connection.hostManifestPending)
                    const Text(
                      'Recibiendo y verificando la lista de bloques...',
                    ),
                  if (state == TransferState.pending &&
                      !c.connection.hostManifestPending) ...[
                    FilledButton(
                      onPressed: () =>
                          userAction(context, () async => c.acceptUpload()),
                      child: const Text('Aceptar archivo'),
                    ),
                    OutlinedButton(
                      onPressed: () =>
                          userAction(context, () async => c.rejectUpload()),
                      child: const Text('Rechazar'),
                    ),
                  ],
                  if (state == TransferState.transferring) ...[
                    LinearProgressIndicator(
                      value: metadata.size == 0
                          ? null
                          : (c.connection.hostBytes / metadata.size).clamp(
                              0,
                              1,
                            ),
                    ),
                    Text(
                      '${fileSize(c.connection.hostBytes)} de ${fileSize(metadata.size)}',
                    ),
                  ],
                ],
              ],
            ),
          if (!c.connection.isWindows) ...[
            if (c.connection.compatibilityMode)
              OutlinedButton.icon(
                onPressed: c.connection.connected && !c.occupied
                    ? () => userAction(context, c.checkOffer)
                    : null,
                icon: const Icon(Icons.refresh),
                label: const Text('Consultar ofertas del anfitrión'),
              ),
            const SizedBox(height: 16),
            if (incoming != null &&
                incoming.direction == TransferDirection.windowsToAndroid &&
                incoming.state == TransferState.pending)
              SectionCard(
                children: [
                  Text(
                    'Solicitud recibida',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  Text(incoming.metadata.name),
                  Text(fileSize(incoming.metadata.size)),
                  const Text('Origen: anfitrión Windows verificado'),
                  const Text(
                    'Destino: almacenamiento privado de LocalDrop; podrás exportar una copia desde Historial.',
                  ),
                  FilledButton(
                    onPressed: c.occupied
                        ? null
                        : () => userAction(context, c.acceptDownload),
                    child: const Text('Aceptar y guardar'),
                  ),
                  OutlinedButton(
                    onPressed: c.occupied
                        ? null
                        : () => userAction(context, c.rejectDownload),
                    child: const Text('Rechazar'),
                  ),
                ],
              ),
          ],
          if (c.busy)
            SectionCard(
              children: [
                LinearProgressIndicator(
                  value: c.progressTotal == 0
                      ? null
                      : (c.progressBytes / c.progressTotal).clamp(0, 1),
                  semanticsLabel: 'Progreso de transferencia',
                ),
                Text(
                  '${fileSize(c.progressBytes)} de ${fileSize(c.progressTotal)}',
                ),
                if (c.bytesPerSecond case final rate?)
                  Text(
                    '${fileSize(rate.round())}/s · ${c.remaining!.inSeconds} s restantes estimados',
                  ),
                if (c.connection.client is V2Client &&
                    (c.connection.client as V2Client).supportsChunks)
                  OutlinedButton(
                    onPressed: () => userAction(context, c.pauseCurrent),
                    child: const Text('Pausar'),
                  ),
                OutlinedButton(
                  onPressed: () => userAction(context, c.cancelCurrent),
                  child: const Text('Cancelar transferencia'),
                ),
              ],
            ),
          Builder(
            builder: (context) {
              final activeOpId = c.connection.isWindows
                  ? c.connection.host?.v2?.current?.id
                  : c.connection.client?.activeId;
              final visibleRecoverable = c.recoverableOperations
                  .where(
                    (op) =>
                        op.id != activeOpId ||
                        op.state == 'interrupted' ||
                        op.state == 'paused',
                  )
                  .toList();
              if (visibleRecoverable.isEmpty && c.managedBytes <= 0) {
                return const SizedBox.shrink();
              }
              return SectionCard(
                children: [
                  Text(
                    'Operaciones y espacio temporal',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  Text('Espacio temporal ocupado: ${fileSize(c.managedBytes)}'),
                  for (final op in visibleRecoverable)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            '${op.name} · ${fileSize(op.size)} · ${stateLabel(op.state)}',
                          ),
                          if (op.state == 'interrupted' || op.state == 'paused')
                            Text(
                              c.connection.isWindows
                                  ? 'En espera de reanudación desde Android (o pulsa Descartar para liberar el espacio temporal).'
                                  : 'Requiere nuevo emparejamiento y confirmación explícita para reanudar.',
                            ),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              if (!c.connection.isWindows &&
                                  (op.state == 'interrupted' ||
                                      op.state == 'paused'))
                                OutlinedButton(
                                  onPressed: c.occupied
                                      ? null
                                      : () => userAction(
                                          context,
                                          () => c.confirmResume(op.id),
                                        ),
                                  child: const Text('Confirmar reanudación'),
                                ),
                              TextButton(
                                onPressed: c.occupied
                                    ? null
                                    : () async {
                                        final confirmed =
                                            await showDialog<bool>(
                                              context: context,
                                              builder: (dialogContext) =>
                                                  AlertDialog(
                                                    title: const Text(
                                                      'Descartar operación',
                                                    ),
                                                    content: Text(
                                                      'Se eliminarán los datos temporales de "${op.name}". Los archivos ya guardados se conservan.',
                                                    ),
                                                    actions: [
                                                      TextButton(
                                                        onPressed: () =>
                                                            Navigator.pop(
                                                              dialogContext,
                                                              false,
                                                            ),
                                                        child: const Text(
                                                          'Cancelar',
                                                        ),
                                                      ),
                                                      FilledButton(
                                                        onPressed: () =>
                                                            Navigator.pop(
                                                              dialogContext,
                                                              true,
                                                            ),
                                                        child: const Text(
                                                          'Descartar',
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                            ) ??
                                            false;
                                        if (confirmed && context.mounted) {
                                          await userAction(
                                            context,
                                            () => c.discardOperation(op.id),
                                          );
                                        }
                                      },
                                child: const Text('Descartar'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
          if (!c.occupied &&
              !c.hasPrepared &&
              c.queueItems.isEmpty &&
              metadata == null &&
              incoming == null)
            const EmptyState(
              icon: Icons.swap_horiz_rounded,
              title: 'Todo listo para compartir',
              message: 'Conecta tus equipos y elige un archivo. Cada transferencia requiere aceptación.',
            ),
          const Text(
            'El envío termina cuando se verifica el archivo y se confirma su guardado.',
          ),
        ],
      );
    },
  );
}
