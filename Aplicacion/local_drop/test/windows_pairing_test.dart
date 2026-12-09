import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_drop/domain/pairing_code.dart';
import 'package:local_drop/infrastructure/windows_pairing.dart';

import 'support/tls_fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Windows starts TLS with an immutable platform-channel response',
    () async {
      const channel = 'localdrop/windows_pairing';
      const codec = StandardMethodCodec();
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final fixture = generateSelfSignedLoopbackFixture();
      final certificate = publicCertificateDer(fixture.certificatePem);
      final reply = codec.encodeSuccessEnvelope({
        'certificate': certificate,
        'privateKey': fixture.privateKeyPkcs8Der,
        'expires': DateTime.now()
            .add(const Duration(days: 1))
            .millisecondsSinceEpoch,
      }).asUnmodifiableView();
      messenger.setMockMessageHandler(channel, (request) async {
        expect(codec.decodeMethodCall(request!).method, 'hostIdentity');
        return reply;
      });
      addTearDown(() => messenger.setMockMessageHandler(channel, null));

      final address = InternetAddress.loopbackIPv4;
      final identity = await WindowsPairing.autoIdentity(address);
      expect(identity.certificateDer, certificate);
      final server = await HttpServer.bindSecure(address, 0, identity.context);
      addTearDown(() => server.close(force: true));
      server.listen((request) => request.response.close());

      final socket = await SecureSocket.connect(
        address.address,
        server.port,
        context: SecurityContext(withTrustedRoots: false)
          ..setTrustedCertificatesBytes(pemCertificate(certificate)),
        timeout: const Duration(seconds: 5),
      );
      addTearDown(socket.destroy);
      expect(socket.peerCertificate?.der, certificate);
    },
  );
}
