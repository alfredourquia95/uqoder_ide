class UqoderApiException implements Exception {
  const UqoderApiException(this.message, {this.category});

  static const String conflictCategory = 'conflict';

  final String message;
  final String? category;

  @override
  String toString() => message;
}

String uqoderErrorMessage(Object error) {
  return error is UqoderApiException ? error.message : error.toString();
}
