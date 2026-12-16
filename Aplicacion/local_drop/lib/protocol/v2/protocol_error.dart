class ProtocolError implements Exception {
  const ProtocolError(this.status, this.code);
  final int status;
  final String code;
}
