import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'domain/transfer.dart';
import 'presentation/app_controller.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const LocalDropApp());
}

class LocalDropApp extends StatelessWidget {
  const LocalDropApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'LocalDrop',
    theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal)),
    home: const LocalDropPage(),
  );
}

class LocalDropPage extends StatefulWidget {
  const LocalDropPage({super.key});

  @override
  State<LocalDropPage> createState() => _LocalDropPageState();
}

class _LocalDropPageState extends State<LocalDropPage> {
  final controller = LocalDropController();
  final ip = TextEditingController();
  final port = TextEditingController(text: '45455');
  final token = TextEditingController();
  final name = TextEditingController();
  int page = 0;
  String? error;
  bool showHostToken = false;
  Timer? hideHostToken;

  void revealHostToken() {
    hideHostToken?.cancel();
    setState(() => showHostToken = true);
    hideHostToken = Timer(const Duration(seconds: 90), () {
      if (mounted) setState(() => showHostToken = false);
    });
  }

  @override
  void initState() {
    super.initState();
    controller.addListener(_changed);
    controller.initialize().then((_) {
      if (mounted) name.text = controller.settings?.displayName ?? 'LocalDrop';
    });
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  Future<void> act(Future<void> Function() action) async {
    setState(() => error = null);
    try {
      await action();
    } catch (failure) {
      if (mounted) setState(() => error = '$failure');
    }
  }

  int get selectedPort => int.tryParse(port.text.trim()) ?? -1;

  @override
  void dispose() {
    hideHostToken?.cancel();
    controller.removeListener(_changed);
    controller.dispose();
    ip.dispose();
    port.dispose();
    token.dispose();
    name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('LocalDrop')),
      body: Column(
        children: [
          if (error != null)
            MaterialBanner(
              content: Text(error!),
              actions: [
                TextButton(
                  onPressed: () => setState(() => error = null),
                  child: const Text('Cerrar'),
                ),
              ],
            ),
          Expanded(
            child: IndexedStack(
              index: page,
              children: [_connection(), _transfer(), _history()],
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: page,
        onDestinationSelected: (index) => setState(() => page = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.wifi), label: 'Conexión'),
          NavigationDestination(
            icon: Icon(Icons.swap_horiz),
            label: 'Transferencia',
          ),
          NavigationDestination(icon: Icon(Icons.history), label: 'Historial'),
        ],
      ),
    );
  }

  Widget _connection() {
    final windows = controller.isWindows;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          windows ? 'Anfitrión Windows' : 'Cliente Android',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 8),
        Text('Estado: ${controller.status}'),
        const SizedBox(height: 12),
        TextField(
          controller: name,
          decoration: const InputDecoration(labelText: 'Nombre local'),
        ),
        FilledButton.tonal(
          onPressed: () => act(() => controller.rename(name.text)),
          child: const Text('Guardar nombre'),
        ),
        if (windows) ...[
          const SizedBox(height: 12),
          DropdownButton<InternetAddress>(
            value: controller.selectedAddress,
            hint: const Text('Sin IPv4 LAN disponible'),
            isExpanded: true,
            items: controller.addresses
                .map(
                  (address) => DropdownMenuItem(
                    value: address,
                    child: Text('IP local: ${address.address}'),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) controller.chooseAddress(value);
            },
          ),
          TextField(
            controller: port,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Puerto HTTPS'),
          ),
          OutlinedButton(
            onPressed: () => act(controller.chooseHostCertificate),
            child: Text(
              controller.hostCertificatePath == null
                  ? 'Elegir certificado público PEM'
                  : 'Certificado elegido',
            ),
          ),
          OutlinedButton(
            onPressed: () => act(controller.chooseHostKey),
            child: Text(
              controller.hostKeyPath == null
                  ? 'Elegir clave privada local'
                  : 'Clave elegida',
            ),
          ),
          if (controller.certificateFingerprint != null)
            SelectableText(
              'Huella SHA-256 DER: ${controller.certificateFingerprint}',
            ),
          const SizedBox(height: 8),
          if (controller.host?.running != true)
            FilledButton(
              onPressed: () => act(() async {
                hideHostToken?.cancel();
                setState(() => showHostToken = false);
                await controller.startHost(selectedPort);
              }),
              child: const Text('Iniciar anfitrión'),
            )
          else ...[
            Text(
              'HTTPS en ${controller.selectedAddress?.address}:${controller.host?.port}',
            ),
            const Text('Token temporal disponible.'),
            FilledButton.tonal(
              onPressed: revealHostToken,
              child: const Text('Mostrar token 90 segundos'),
            ),
            if (showHostToken && controller.token != null)
              SelectableText(controller.token!),
            FilledButton.tonal(
              onPressed: controller.token == null
                  ? null
                  : () async {
                      await Clipboard.setData(
                        ClipboardData(text: controller.token!),
                      );
                    },
              child: const Text('Copiar token temporal'),
            ),
            Text('Expira: ${controller.host?.expires?.toLocal()}'),
            FilledButton.tonal(
              onPressed: () => act(() async {
                hideHostToken?.cancel();
                setState(() => showHostToken = false);
                await controller.stopHost();
              }),
              child: const Text('Detener anfitrión'),
            ),
          ],
        ] else ...[
          TextField(
            controller: ip,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'IPv4 del anfitrión'),
          ),
          TextField(
            controller: port,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Puerto HTTPS'),
          ),
          OutlinedButton(
            onPressed: () => act(controller.chooseTrustedCertificate),
            child: const Text('Importar certificado público PEM'),
          ),
          if (controller.certificateFingerprint != null) ...[
            SelectableText(
              'Huella SHA-256 DER importada: ${controller.certificateFingerprint}',
            ),
            CheckboxListTile(
              value: controller.fingerprintConfirmed,
              onChanged: (value) =>
                  controller.confirmFingerprint(value ?? false),
              title: const Text(
                'Comprobé esta huella por un canal independiente',
              ),
            ),
          ],
          TextField(
            controller: token,
            obscureText: true,
            autocorrect: false,
            decoration: const InputDecoration(labelText: 'Token temporal'),
          ),
          if (!controller.connected)
            FilledButton(
              onPressed: () => act(
                () => controller.connect(
                  ip.text.trim(),
                  selectedPort,
                  token.text.trim(),
                ),
              ),
              child: const Text('Conectar y verificar'),
            )
          else
            FilledButton.tonal(
              onPressed: controller.disconnect,
              child: const Text('Desconectar'),
            ),
        ],
      ],
    );
  }

  Widget _transfer() {
    final host = controller.host;
    final metadata = controller.hostMetadata;
    final state = controller.hostState;
    final incoming = controller.remoteOffer;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Transferencia', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(controller.status),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: controller.busy ? null : () => act(controller.pickSource),
          child: const Text('Elegir un archivo (0–50 MiB)'),
        ),
        if (controller.prepared != null)
          Text(
            '${controller.prepared!.metadata.name} · ${controller.prepared!.metadata.size} bytes',
          ),
        if (controller.isWindows) ...[
          FilledButton(
            onPressed: host?.running == true && controller.prepared != null
                ? () => act(controller.offerDownload)
                : null,
            child: const Text('Ofrecer a Android (P1)'),
          ),
          if (metadata != null) ...[
            Text('Operación: ${host?.coordinator.id} · ${state?.name}'),
            Text('${metadata.name} · ${metadata.size} bytes'),
            if (state == TransferState.pending &&
                controller.hostDirection ==
                    TransferDirection.androidToWindows) ...[
              FilledButton(
                onPressed: controller.acceptUpload,
                child: const Text('Aceptar archivo'),
              ),
              OutlinedButton(
                onPressed: controller.rejectUpload,
                child: const Text('Rechazar'),
              ),
            ],
            if (state == TransferState.transferring)
              Text(
                'Recibidos: ${host?.receivedBytes ?? 0} / ${metadata.size} bytes',
              ),
          ],
        ] else ...[
          FilledButton(
            onPressed:
                controller.connected &&
                    controller.prepared != null &&
                    !controller.busy
                ? () => act(controller.send)
                : null,
            child: const Text('Ofrecer y enviar a Windows'),
          ),
          OutlinedButton(
            onPressed: controller.connected && !controller.busy
                ? () => act(controller.checkOffer)
                : null,
            child: const Text('Consultar oferta de Windows (P1)'),
          ),
          if (incoming != null &&
              incoming.direction == TransferDirection.windowsToAndroid &&
              incoming.state == TransferState.pending) ...[
            Text(
              'Oferta: ${incoming.metadata.name} · ${incoming.metadata.size} bytes',
            ),
            FilledButton(
              onPressed: () => act(controller.acceptDownload),
              child: const Text('Aceptar y descargar'),
            ),
            OutlinedButton(
              onPressed: () => act(controller.rejectDownload),
              child: const Text('Rechazar oferta'),
            ),
          ],
        ],
        if (controller.busy) ...[
          LinearProgressIndicator(
            value: controller.progressTotal == 0
                ? null
                : controller.progressBytes / controller.progressTotal,
          ),
          Text(
            '${controller.progressBytes} / ${controller.progressTotal} bytes',
          ),
          OutlinedButton(
            onPressed: () => act(controller.cancelCurrent),
            child: const Text('Cancelar'),
          ),
        ],
        const SizedBox(height: 8),
        const Text(
          'El 100 % de bytes no confirma el guardado. El éxito se muestra tras verificar y recibir confirmación.',
        ),
      ],
    );
  }

  Widget _history() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Historial local',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        OutlinedButton(
          onPressed: () => act(controller.reloadHistory),
          child: const Text('Actualizar'),
        ),
        if (controller.records.isEmpty)
          const Text('Todavía no hay transferencias.'),
        for (final row in controller.records)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    row.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text('${row.direction} · ${row.status} · ${row.size} bytes'),
                  Text('SHA-256: ${row.sha256}'),
                  Text('Fecha: ${row.finishedAt.toLocal()}'),
                  Text(
                    'Duración: ${row.finishedAt.difference(row.startedAt).inMilliseconds} ms',
                  ),
                  if (row.averageBytesPerSecond != null)
                    Text(
                      'Tasa media de operación: ${row.averageBytesPerSecond!.toStringAsFixed(1)} B/s',
                    ),
                  if (row.localPath != null) ...[
                    SelectableText('Ubicación privada: ${row.localPath}'),
                    TextButton(
                      onPressed: () => act(() async {
                        await controller.export(row);
                      }),
                      child: const Text('Exportar copia'),
                    ),
                  ],
                  if (row.error != null) Text('Error: ${row.error}'),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
