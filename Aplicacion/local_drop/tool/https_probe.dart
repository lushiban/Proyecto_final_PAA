// L-AC-02: local-only HTTPS viability probe. Certificates and keys stay outside Git.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

Future<void> main(List<String> args) async {
  if (args.length != 1) {
    throw ArgumentError('Pass private temporary fixture directory');
  }
  final root = Directory(args.single);
  final expected = File('${root.path}${Platform.pathSeparator}expected.crt');
  final token = base64Url.encode(
    List<int>.generate(32, (_) => Random.secure().nextInt(256)),
  );
  final clientContext = SecurityContext(withTrustedRoots: false)
    ..setTrustedCertificatesBytes(expected.readAsBytesSync());

  Future<HttpServer> server(
    String prefix,
    void Function(HttpRequest) onRequest,
  ) {
    final context = SecurityContext()
      ..useCertificateChain('${root.path}${Platform.pathSeparator}$prefix.crt')
      ..usePrivateKey('${root.path}${Platform.pathSeparator}$prefix.key');
    return HttpServer.bindSecure(InternetAddress.loopbackIPv4, 0, context).then(
      (value) {
        value.listen(onRequest);
        return value;
      },
    );
  }

  HttpClient client() {
    final http = HttpClient(context: clientContext);
    http.findProxy = (_) => 'DIRECT';
    http.connectionTimeout = const Duration(seconds: 5);
    http.maxConnectionsPerHost = 1;
    return http;
  }

  var validRequests = 0;
  final good = await server('expected', (request) async {
    validRequests++;
    request.response.statusCode =
        request.headers.value(HttpHeaders.authorizationHeader) ==
            'Bearer $token'
        ? HttpStatus.noContent
        : HttpStatus.unauthorized;
    await request.response.close();
  });
  try {
    final http = client();
    try {
      final request = await http.getUrl(
        Uri.parse('https://127.0.0.1:${good.port}/lite/v1/session'),
      );
      request.followRedirects = false;
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      final response = await request.close();
      await response.drain<void>();
      if (response.statusCode != HttpStatus.noContent || validRequests != 1) {
        throw StateError('Expected verified request and 204');
      }
      final absent = await http.getUrl(
        Uri.parse('https://127.0.0.1:${good.port}/lite/v1/session'),
      );
      final absentResponse = await absent.close();
      await absentResponse.drain<void>();
      if (absentResponse.statusCode != HttpStatus.unauthorized) {
        throw StateError('Missing token was accepted');
      }
      stdout.writeln(
        'verified_certificate=PASS authenticated_204=PASS missing_token_401=PASS',
      );
    } finally {
      http.close(force: true);
    }
  } finally {
    await good.close(force: true);
  }

  var wrongRequests = 0;
  final wrong = await server('wrong', (request) async {
    wrongRequests++;
    request.response.statusCode = HttpStatus.internalServerError;
    await request.response.close();
  });
  try {
    final http = client();
    try {
      try {
        final request = await http.getUrl(
          Uri.parse('https://127.0.0.1:${wrong.port}/lite/v1/session'),
        );
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
        final response = await request.close();
        await response.drain<void>();
        throw StateError('Unexpected certificate was accepted');
      } on HandshakeException {
        if (wrongRequests != 0) {
          throw StateError('Sensitive HTTP reached wrong server');
        }
        stdout.writeln(
          'wrong_certificate_rejected=PASS sensitive_http_before_verify=0',
        );
      }
    } finally {
      http.close(force: true);
    }
  } finally {
    await wrong.close(force: true);
  }
}
