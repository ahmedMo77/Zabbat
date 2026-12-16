import 'package:data_shared/data_shared.dart';
import 'package:flutter_test/flutter_test.dart';

/// The server writes its own messages in English, so they have to reach the person as they are.
/// These tests pin the order: a known auth code first, then the server's own text, then the generic line.
void main() {
  test('a known auth code wins over the server text', () {
    expect(
      serverErrorMessage(data: {'code': 'invalid_credentials', 'message': 'Invalid email or password.'}),
      'الإيميل أو الباسورد غلط.',
    );
  });

  test('an English message is shown as it comes, not replaced', () {
    const msg = 'The Email field is not a valid e-mail address.';
    expect(serverErrorMessage(data: {'message': msg}, statusCode: 400), msg);
  });

  test('a validation body shows the first per-field error', () {
    expect(
      serverErrorMessage(data: {
        'title': 'One or more validation errors occurred.',
        'status': 400,
        'errors': {
          'Email': ['The Email field is not a valid e-mail address.'],
          'Password': ['The Password must be at least 8 characters.'],
        },
      }, statusCode: 400),
      'The Email field is not a valid e-mail address.',
    );
  });

  test('a per-field error given as a plain string is used too', () {
    expect(
      serverErrorMessage(data: {'errors': {'Phone': 'Phone is required.'}}, statusCode: 400),
      'Phone is required.',
    );
  });

  test('a problem detail is used when there is no message', () {
    expect(serverErrorMessage(data: {'detail': 'Request failed.'}, statusCode: 500), 'Request failed.');
  });

  test('the generic line appears only when the response carries no text at all', () {
    expect(serverErrorMessage(data: {}, statusCode: 500), genericServerError);
    expect(serverErrorMessage(data: {'status': 500}, statusCode: 500), genericServerError);
  });

  test('a 401 with no body still says the session ended', () {
    expect(serverErrorMessage(statusCode: 401), 'الجلسة انتهت. سجّل دخول تاني.');
  });

  test('no connection and a timeout keep their own lines', () {
    expect(serverErrorMessage(connectionError: true), contains('مفيش اتصال بالإنترنت'));
    expect(serverErrorMessage(timeout: true), contains('السيرفر مش بيرد'));
  });
}
