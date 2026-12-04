import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Error returned by the API (or by the network) in a form the UI can show.
class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);

  /// HTTP status code, or 0 when the server could not be reached.
  final int statusCode;
  final String message;

  @override
  String toString() => message;
}

/// Thin HTTP client for the Digital Library REST API.
///
/// The Flutter app never calls Open Library directly: every request goes
/// to our own AdonisJS API, which owns the business rules and the secrets.
class ApiClient {
  ApiClient({http.Client? httpClient}) : _http = httpClient ?? http.Client();

  /// Override with `--dart-define=API_URL=http://10.0.2.2:3333/api` on Android.
  static const String baseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://localhost:3333/api',
  );

  static const Duration _timeout = Duration(seconds: 15);

  final http.Client _http;

  /// Access token kept in memory only: closing the app signs the user out.
  String? token;

  Future<dynamic> get(String path) => _send('GET', path);

  Future<dynamic> post(String path, [Map<String, dynamic>? body]) =>
      _send('POST', path, body);

  Future<dynamic> patch(String path, [Map<String, dynamic>? body]) =>
      _send('PATCH', path, body);

  Future<dynamic> delete(String path) => _send('DELETE', path);

  Future<dynamic> _send(
    String method,
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    final request = http.Request(method, Uri.parse('$baseUrl$path'));
    request.headers.addAll({
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    });
    if (body != null) {
      request.body = jsonEncode(body);
    }

    final http.Response response;
    try {
      final streamed = await _http.send(request).timeout(_timeout);
      response = await http.Response.fromStream(streamed);
    } on TimeoutException {
      throw const ApiException(0, 'The server took too long to answer.');
    } catch (_) {
      throw const ApiException(
        0,
        'Cannot reach the server. Check that the API is running.',
      );
    }

    final data = _decode(response.body);
    if (response.statusCode >= 400) {
      throw ApiException(response.statusCode, errorMessageFrom(data));
    }
    return data;
  }

  static dynamic _decode(String body) {
    if (body.isEmpty) {
      return null;
    }
    try {
      return jsonDecode(body);
    } on FormatException {
      return null;
    }
  }

  /// AdonisJS sends `{ "message": "..." }` for our own errors and
  /// `{ "errors": [{ "message": "..." }] }` for validation and auth errors.
  static String errorMessageFrom(dynamic data) {
    if (data is Map) {
      final message = data['message'];
      if (message is String && message.isNotEmpty) {
        return message;
      }
      final errors = data['errors'];
      if (errors is List && errors.isNotEmpty && errors.first is Map) {
        return (errors.first as Map)['message'].toString();
      }
    }
    return 'Request failed';
  }
}
