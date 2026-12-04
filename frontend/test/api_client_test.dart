import 'dart:convert';

import 'package:digital_library/core/api_client.dart';
import 'package:digital_library/services/library_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('default API base URL is configured', () {
    expect(ApiClient.baseUrl, isNotEmpty);
  });

  test('a new client starts without a token', () {
    expect(ApiClient().token, isNull);
  });

  test('signing in stores the token and sends it afterwards', () async {
    final seenHeaders = <String?>[];
    final client = MockClient((request) async {
      seenHeaders.add(request.headers['Authorization']);
      if (request.url.path.endsWith('/auth/login')) {
        return http.Response(
          jsonEncode({
            'token': 'oat_test',
            'user': {
              'id': 1,
              'fullName': 'Demo Student',
              'email': 'student@library.test',
              'role': 'student',
            },
          }),
          200,
        );
      }
      return http.Response('[]', 200);
    });
    final repository = LibraryRepository(ApiClient(httpClient: client));

    final user = await repository.signIn(
      email: 'student@library.test',
      password: 'secret123',
    );
    await repository.fetchBooks();

    expect(user.isAdmin, isFalse);
    expect(seenHeaders, [null, 'Bearer oat_test']);
  });

  test('API errors keep the server message', () async {
    final client = MockClient(
      (_) async =>
          http.Response(jsonEncode({'message': 'No copies available'}), 409),
    );
    final api = ApiClient(httpClient: client);

    expect(
      () => api.patch('/loans/1/approve'),
      throwsA(
        isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 409)
            .having((e) => e.message, 'message', 'No copies available'),
      ),
    );
  });

  test('validation errors use the first field message', () {
    final message = ApiClient.errorMessageFrom({
      'errors': [
        {'message': 'The email field must be a valid email address'},
      ],
    });

    expect(message, 'The email field must be a valid email address');
  });
}
