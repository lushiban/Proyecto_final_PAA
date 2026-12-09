import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../domain/pairing_code.dart';

class PairingScannerPage extends StatefulWidget {
  const PairingScannerPage({super.key});

  @override
  State<PairingScannerPage> createState() => _PairingScannerPageState();
}

class _PairingScannerPageState extends State<PairingScannerPage> {
  bool _accepted = false;
  String? _message;

  void _detect(BarcodeCapture capture) {
    if (_accepted || !mounted) return;
    final codes = capture.barcodes
        .where((barcode) => barcode.format == BarcodeFormat.qrCode)
        .map((barcode) => barcode.rawValue)
        .whereType<String>()
        .toList();
    if (codes.length != 1) return;
    final PairingCode pairing;
    try {
      pairing = PairingCode.parse(codes.single, now: DateTime.now());
    } on FormatException catch (error) {
      if (_message != error.message) setState(() => _message = error.message);
      return;
    }
    _accepted = true;
    Navigator.of(context).pop(pairing);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Escanear QR de LocalDrop')),
    body: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              _message ?? 'Apunta al QR que muestra tu anfitrión Windows.',
            ),
          ),
          Expanded(
            child: MobileScanner(
              onDetect: _detect,
              errorBuilder: (context, error) => Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cámara no disponible. Volver.'),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
