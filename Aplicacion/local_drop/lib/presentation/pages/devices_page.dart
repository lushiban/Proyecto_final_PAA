import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pretty_qr_code/pretty_qr_code.dart';

import '../../domain/app_failure.dart';
import '../../domain/pairing_code.dart';
import '../../infrastructure/discovery_service.dart';
import '../controllers/connection_controller.dart';
import '../pairing_scanner_page.dart';
import '../widgets/page_content.dart';

class DevicesPage extends StatefulWidget {
  const DevicesPage({super.key, required this.controller});
  final ConnectionController controller;
  @override
  State<DevicesPage> createState() => _DevicesPageState();
}

class _DevicesPageState extends State<DevicesPage> {
  ConnectionController get c => widget.controller;
  final ip = TextEditingController();
  final port = TextEditingController(text: '45455');
  final token = TextEditingController();
  final name = TextEditingController();
  bool manualHost = false;
  bool showToken = false;
  bool manualExpanded = false;
  String? qr;
  Timer? _hideQr;
  Timer? _hideToken;

  @override
  void initState() {
    super.initState();
    name.text = c.settings?.displayName ?? 'LocalDrop';
    c.addListener(_changed);
  }

  void _changed() {
    if (!mounted) return;
    setState(() {
      if (!c.canShowHostQr) qr = null;
      if (c.token == null) showToken = false;
    });
  }

  int get selectedPort {
    final result = int.tryParse(port.text.trim());
    if (result == null || result < 1 || result > 65535) {
      throw const AppFailure(
        'invalid_port',
        'El puerto debe ser un número entre 1 y 65535.',
      );
    }
    return result;
  }

  Future<void> _showQr() async {
    final result = await c.hostQr();
    if (!mounted) return;
    setState(() => qr = result);
    _hideQr?.cancel();
    _hideQr = Timer(const Duration(seconds: 90), () {
      if (mounted) setState(() => qr = null);
    });
  }

  Future<void> _scan() async {
    final code = await Navigator.of(context).push<PairingCode>(
      MaterialPageRoute(builder: (_) => const PairingScannerPage()),
    );
    if (!mounted || code == null) return;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Verificar anfitrión'),
        content: const Text(
          'Continúa si escaneaste el código directamente en el equipo con el que quieres conectar.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Conectar'),
          ),
        ],
      ),
    );
    if (accepted == true) await c.connectWithQr(code);
  }

  Future<void> _stop() async {
    var interrupt = false;
    if (c.hostBusy) {
      interrupt =
          await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Hay una transferencia activa'),
              content: const Text(
                'Detener el anfitrión interrumpe la operación. El modo actual requerirá un nuevo envío.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Volver'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Interrumpir y detener'),
                ),
              ],
            ),
          ) ??
          false;
      if (!interrupt) return;
    }
    await c.stopHost(interrupt: interrupt);
  }

  Future<void> _resetPairing() async {
    var interrupt = false;
    if (c.hostBusy) {
      interrupt =
          await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Hay una transferencia activa'),
              content: const Text(
                'Desvincular y generar un nuevo emparejamiento interrumpe la operación en curso. Los archivos ya guardados se conservan.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Volver'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Interrumpir y desvincular'),
                ),
              ],
            ),
          ) ??
          false;
      if (!interrupt) return;
    }
    await c.resetPairing(interrupt: interrupt);
  }

  void _reveal() {
    setState(() => showToken = true);
    _hideToken?.cancel();
    _hideToken = Timer(const Duration(seconds: 90), () {
      if (mounted) setState(() => showToken = false);
    });
  }

  @override
  void dispose() {
    c.removeListener(_changed);
    _hideQr?.cancel();
    _hideToken?.cancel();
    ip.dispose();
    port.dispose();
    token.dispose();
    name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageContent(
    title: 'Dispositivos',
    subtitle:
        'Comparte de forma privada entre tus equipos, en la misma red local.',
    children: [
      SectionCard(
        children: [
          Icon(
            c.isWindows
                ? Icons.desktop_windows_rounded
                : Icons.smartphone_rounded,
            size: 42,
            color: Theme.of(context).colorScheme.primary,
          ),
          Text(
            c.isWindows
                ? 'Este equipo recibe conexiones'
                : 'Conecta con tu equipo Windows',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Semantics(liveRegion: true, child: Text(c.status)),
          if (c.changingHost || c.connecting) const LinearProgressIndicator(),
          if (c.isWindows && c.host == null) ...[
            if (c.selectedAddressLabel != null)
              Text('Red local seleccionada: ${c.selectedAddressLabel}'),
            FilledButton.icon(
              onPressed: c.changingHost
                  ? null
                  : () => userAction(
                      context,
                      () => c.startHost(selectedPort, manual: manualHost),
                    ),
              icon: const Icon(Icons.power_settings_new),
              label: const Text('Iniciar anfitrión'),
            ),
          ],
          if (c.isWindows && c.host != null) ...[
            Text(
              'Escuchando en ${c.selectedAddressLabel ?? c.host!.address!.address}:${c.host!.port}',
            ),
            Text(
              c.discovery.published ? 'Visible para dispositivos de la red' : 'El descubrimiento no está disponible. Puedes conectar por QR o manualmente.',
            ),
            if (c.canShowHostQr)
              FilledButton.icon(
                onPressed: () => userAction(context, _showQr),
                icon: const Icon(Icons.qr_code_2),
                label: const Text('Mostrar QR para conectar'),
              ),
            if (qr != null) ...[
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Semantics(
                    label: 'Código de emparejamiento temporal',
                    child: PrettyQrView.data(
                      data: qr!,
                      errorCorrectLevel: QrErrorCorrectLevel.M,
                      decoration: const PrettyQrDecoration(
                        background: Colors.white,
                        quietZone: PrettyQrQuietZone.modules(4),
                      ),
                      errorBuilder: (_, _, _) => const Text(
                        'Usa la conexión manual para este certificado.',
                      ),
                    ),
                  ),
                ),
              ),
              const Text(
                'Escanéalo desde Android. Se ocultará en 90 segundos.',
              ),
              TextButton(
                onPressed: () => setState(() => qr = null),
                child: const Text('Ocultar QR'),
              ),
            ],
            if (c.hostNetworkChanged)
              const Text(
                'La red cambió. Detén e inicia el anfitrión para volver a emparejar. La operación activa no se cancela automáticamente.',
              ),
            if (c.peerName != null)
              Text(
                c.peerConnected
                    ? 'Conectado en línea: ${c.peerName}'
                    : 'Vinculado (sin conexión): ${c.peerName}',
              ),
            if (c.token == null && !c.hostNetworkChanged && c.peerName == null)
              const Text(
                'El emparejamiento caducó. Genera un nuevo emparejamiento o reinicia el anfitrión.',
              ),
            if (!c.hostNetworkChanged &&
                (!c.canShowHostQr || c.peerName != null))
              OutlinedButton.icon(
                onPressed: c.changingHost
                    ? null
                    : () => userAction(context, _resetPairing),
                icon: const Icon(Icons.link_off_rounded),
                label: const Text('Desvincular y generar nuevo QR'),
              ),
            OutlinedButton(
              onPressed: c.changingHost
                  ? null
                  : () => userAction(context, _stop),
              child: const Text('Detener anfitrión'),
            ),
          ],
          if (!c.isWindows && !c.paired) ...[
            if (Platform.isAndroid)
              FilledButton.icon(
                onPressed: c.connecting
                    ? null
                    : () => userAction(context, _scan),
                icon: const Icon(Icons.qr_code_scanner),
                label: const Text('Escanear QR'),
              ),
            const Text(
              'Abre LocalDrop en Windows e inicia el anfitrión. También puedes conectar manualmente en las opciones avanzadas.',
            ),
          ],
          if (c.paired && !c.connected)
            TextButton.icon(
              onPressed: c.retryConnection,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Reintentar conexión ahora'),
            ),
          if (c.client != null)
            OutlinedButton(
              onPressed: c.disconnect,
              child: const Text('Desconectar'),
            ),
        ],
      ),
      if (c.discovery.platform == DiscoveryPlatform.android && !c.paired)
        SectionCard(
          children: [
            Text(
              'Dispositivos encontrados',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const Text(
              'Encontrar un equipo no verifica su identidad. Confírmala antes de conectar.',
            ),
            if (c.discovery.status == DiscoveryStatus.searching)
              const LinearProgressIndicator(),
            if (c.discovery.status == DiscoveryStatus.unavailable)
              const Text(
                'No se encontraron equipos. La red puede bloquear el descubrimiento; prueba QR o conexión manual.',
              ),
            if (c.discovery.status == DiscoveryStatus.permissionDenied)
              const Text(
                'Permite el acceso a la red local en Ajustes. También es necesario para conectar con QR.',
              ),
            for (final device in c.discovery.hosts)
              ListTile(
                title: Text(device.name),
                subtitle: Text(
                  '${device.ip}:${device.port} · identidad sin verificar',
                ),
                leading: const Icon(Icons.computer),
                onTap: c.connecting
                    ? null
                    : () {
                        c.selectDiscovered(device);
                        setState(() {
                          ip.text = device.ip;
                          port.text = '${device.port}';
                          token.clear();
                          manualExpanded = true;
                        });
                      },
              ),
            OutlinedButton(
              onPressed: () => userAction(context, c.discovery.start),
              child: const Text('Buscar de nuevo'),
            ),
          ],
        ),
      SectionCard(
        children: [
          TextField(
            controller: name,
            maxLength: 64,
            decoration: const InputDecoration(
              labelText: 'Nombre de este dispositivo',
            ),
          ),
          OutlinedButton(
            onPressed: () => userAction(context, () => c.rename(name.text)),
            child: const Text('Guardar nombre'),
          ),
        ],
      ),
      Card(
        child: ExpansionTile(
          key: ValueKey(manualExpanded),
          initiallyExpanded: manualExpanded,
          title: const Text('Opciones avanzadas'),
          subtitle: const Text('Conexión manual y diagnóstico'),
          childrenPadding: const EdgeInsets.all(20),
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Compatibilidad con la versión anterior'),
              subtitle: const Text(
                'Activar solo para conectar con LocalDrop v1. El modo actual usa solicitudes automáticas.',
              ),
              value: c.compatibilityMode,
              onChanged:
                  c.host != null ||
                      c.client != null ||
                      c.connecting ||
                      c.changingHost
                  ? null
                  : c.setCompatibility,
            ),
            if (c.isWindows) ...[
              DropdownButton<InternetAddress>(
                value: c.selectedAddress,
                isExpanded: true,
                hint: const Text('Sin IPv4 disponible'),
                items: c.addresses
                    .map(
                      (address) => DropdownMenuItem(
                        value: address,
                        child: Text(
                          c.addressNames[address.address] != null
                              ? '${address.address} (${c.addressNames[address.address]})'
                              : address.address,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: c.host != null || c.changingHost
                    ? null
                    : (value) {
                        if (value != null) c.chooseAddress(value);
                      },
              ),
              TextButton(
                onPressed: c.host != null
                    ? null
                    : () => userAction(context, () async {
                        await c.refreshAddresses();
                        _changed();
                      }),
                child: const Text('Actualizar interfaces de red'),
              ),
            ] else
              TextField(
                controller: ip,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'IPv4 del anfitrión',
                ),
              ),
            const SizedBox(height: 12),
            TextField(
              controller: port,
              enabled: c.host == null && !c.changingHost && !c.paired,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Puerto HTTPS'),
            ),
            const SizedBox(height: 12),
            if (c.isWindows && c.host == null) ...[
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Usar identidad PEM manual'),
                value: manualHost,
                onChanged: c.changingHost
                    ? null
                    : (value) => setState(() => manualHost = value),
              ),
              if (manualHost) ...[
                OutlinedButton(
                  onPressed: () => userAction(context, c.chooseHostCertificate),
                  child: const Text('Elegir certificado público'),
                ),
                OutlinedButton(
                  onPressed: () => userAction(context, c.chooseHostKey),
                  child: const Text('Elegir clave privada local'),
                ),
              ],
            ],
            if (!c.isWindows && !c.paired) ...[
              OutlinedButton(
                onPressed: () =>
                    userAction(context, c.chooseTrustedCertificate),
                child: const Text('Importar certificado público'),
              ),
              if (c.certificateFingerprint != null)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Comprobé la huella por un canal independiente',
                  ),
                  value: c.fingerprintConfirmed,
                  onChanged: (value) => c.confirmFingerprint(value ?? false),
                ),
              TextField(
                controller: token,
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                decoration: const InputDecoration(labelText: 'Token temporal'),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: c.connecting
                    ? null
                    : () => userAction(
                        context,
                        () => c.connect(
                          ip.text.trim(),
                          selectedPort,
                          token.text.trim(),
                        ),
                      ),
                child: const Text('Conectar y verificar'),
              ),
            ],
            if (c.certificateFingerprint != null)
              SelectableText('Huella SHA-256: ${c.certificateFingerprint}'),
            if (c.host != null) ...[
              Text('HTTPS ${c.host!.address!.address}:${c.host!.port}'),
              OutlinedButton(
                onPressed: () => userAction(context, c.saveHostCertificate),
                child: const Text('Guardar certificado público'),
              ),
              if (c.token != null) ...[
                TextButton(
                  onPressed: _reveal,
                  child: const Text('Mostrar token 90 segundos'),
                ),
                if (showToken) SelectableText(c.token!),
                TextButton(
                  onPressed: () => userAction(
                    context,
                    () => Clipboard.setData(ClipboardData(text: c.token!)),
                  ),
                  child: const Text('Copiar token temporal'),
                ),
              ],
              if (c.host!.historyWriteFailed)
                const Text(
                  'No se pudo registrar un resultado. Comprueba el almacenamiento.',
                ),
            ],
          ],
        ),
      ),
    ],
  );
}
