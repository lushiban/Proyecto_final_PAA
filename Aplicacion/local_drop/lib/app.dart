import 'package:flutter/material.dart';

import 'app_runtime.dart';
import 'domain/app_failure.dart';
import 'domain/transfer.dart';
import 'presentation/pages/devices_page.dart';
import 'presentation/pages/history_page.dart';
import 'presentation/pages/transfers_page.dart';
import 'presentation/theme/app_theme.dart';

class LocalDropApp extends StatefulWidget {
  const LocalDropApp({super.key, this.runtime});
  final AppRuntime? runtime;
  @override
  State<LocalDropApp> createState() => _LocalDropAppState();
}

class _LocalDropAppState extends State<LocalDropApp>
    with WidgetsBindingObserver {
  late Future<AppRuntime> _opening;
  AppRuntime? _owned;
  AppRuntime? _active;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _opening = _open();
  }

  Future<AppRuntime> _open() async {
    if (widget.runtime != null) {
      _active = widget.runtime;
      return widget.runtime!;
    }
    final runtime = await AppRuntime.open();
    if (!mounted) {
      runtime.dispose();
    } else {
      _owned = runtime;
      _active = runtime;
    }
    return runtime;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _active?.connection.onAppResumed();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _active = null;
    _owned?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'LocalDrop',
    debugShowCheckedModeBanner: false,
    theme: localDropTheme(Brightness.light),
    darkTheme: localDropTheme(Brightness.dark),
    home: FutureBuilder<AppRuntime>(
      future: _opening,
      builder: (context, snapshot) {
        if (snapshot.hasData) return _Shell(runtime: snapshot.data!);
        return Scaffold(
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: snapshot.hasError
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.error_outline, size: 40),
                          const SizedBox(height: 16),
                          Text(AppFailure.from(snapshot.error!).message),
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: () => setState(() => _opening = _open()),
                            child: const Text('Reintentar inicio'),
                          ),
                        ],
                      )
                    : const CircularProgressIndicator(
                        semanticsLabel: 'Abriendo LocalDrop',
                      ),
              ),
            ),
          ),
        );
      },
    ),
  );
}

class _Shell extends StatefulWidget {
  const _Shell({required this.runtime});
  final AppRuntime runtime;
  @override
  State<_Shell> createState() => _ShellState();
}

class _ShellState extends State<_Shell> {
  int index = 0;
  @override
  void initState() {
    super.initState();
    widget.runtime.transfers.addListener(_changed);
    widget.runtime.connection.addListener(_changed);
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.runtime.transfers.removeListener(_changed);
    widget.runtime.connection.removeListener(_changed);
    super.dispose();
  }

  bool get incoming =>
      widget.runtime.transfers.remoteOffer?.state == TransferState.pending ||
      (widget.runtime.connection.hostState == TransferState.pending &&
          widget.runtime.connection.hostDirection ==
              TransferDirection.androidToWindows);
  void select(int value) {
    setState(() => index = value);
    if (value == 2) widget.runtime.history.reload();
  }

  static const destinations = [
    (Icons.devices_rounded, 'Dispositivos'),
    (Icons.swap_horiz_rounded, 'Transferencias'),
    (Icons.history_rounded, 'Historial'),
  ];
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final wide = constraints.maxWidth >= 840;
      return Scaffold(
        appBar: AppBar(
          title: const Text(
            'LocalDrop',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              if (widget.runtime.connection.pendingPairRequest != null &&
                  index != 0)
                MaterialBanner(
                  forceActionsBelow: true,
                  content: Text(
                    '"${widget.runtime.connection.pendingPairRequest!.deviceName}" solicita conectarse con código de verificación.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => select(0),
                      child: const Text('Ver código'),
                    ),
                  ],
                ),
              if (incoming && index != 1)
                MaterialBanner(
                  forceActionsBelow: true,
                  content: const Text(
                    'Tienes una solicitud de archivo pendiente de aceptar.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => select(1),
                      child: const Text('Revisar solicitud'),
                    ),
                  ],
                ),
              if (!incoming &&
                  widget.runtime.transfers.queueItems.isNotEmpty &&
                  index != 1)
                MaterialBanner(
                  forceActionsBelow: true,
                  content: Text(
                    'Tienes ${widget.runtime.transfers.queueItems.length} elemento(s) en la cola para revisar antes de enviar.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => select(1),
                      child: const Text('Revisar cola'),
                    ),
                  ],
                ),
              Expanded(
                child: Row(
                  children: [
                    if (wide) ...[
                      NavigationRail(
                        selectedIndex: index,
                        onDestinationSelected: select,
                        labelType: NavigationRailLabelType.all,
                        destinations: [
                          for (final item in destinations)
                            NavigationRailDestination(
                              icon: Icon(item.$1),
                              label: Text(item.$2),
                            ),
                        ],
                      ),
                      const VerticalDivider(width: 1),
                    ],
                    Expanded(
                      child: FocusTraversalGroup(
                        child: IndexedStack(
                          index: index,
                          children: [
                            DevicesPage(controller: widget.runtime.connection),
                            TransfersPage(controller: widget.runtime.transfers),
                            HistoryPage(controller: widget.runtime.history),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: wide
            ? null
            : NavigationBar(
                selectedIndex: index,
                onDestinationSelected: select,
                destinations: [
                  for (final item in destinations)
                    NavigationDestination(icon: Icon(item.$1), label: item.$2),
                ],
              ),
      );
    },
  );
}
