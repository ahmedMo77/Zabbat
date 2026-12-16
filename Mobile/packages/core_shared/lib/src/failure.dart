/// One shared error type across the app. The domain layer knows nothing about Dio or HTTP.
class Failure {
  const Failure(this.message, {this.code});
  final String message;
  final String? code;

  @override
  String toString() => 'Failure($message)';
}
