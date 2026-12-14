/// Uma fonte externa não respondeu ou respondeu algo que o app não entende.
class SourceException implements Exception {
  const SourceException(this.message);

  final String message;

  @override
  String toString() => 'SourceException: $message';
}
