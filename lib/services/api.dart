import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiException implements Exception {
  final String message;
  final int code;
  ApiException(this.message, [this.code = 0]);
  @override
  String toString() => message;
}

class Api {
  // Server address
  static const String baseUrl = 'https://grocery.droplomart.com/api';

  static String? token;
  static void Function()? onUnauthorized;

  static Future<void> loadToken() async {
    final p = await SharedPreferences.getInstance();
    token = p.getString('token');
  }

  static Future<void> saveToken(String? t) async {
    token = t;
    final p = await SharedPreferences.getInstance();
    if (t == null) {
      await p.remove('token');
    } else {
      await p.setString('token', t);
    }
  }

  static Map<String, String> _headers() => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  /// GET  e.g. Api.get('products.php', {'q': 'rice'})
  static Future<dynamic> get(String file,
      [Map<String, dynamic> query = const {}]) {
    final params = <String, String>{};
    query.forEach((k, v) {
      if (v != null) params[k] = v.toString();
    });
    if (token != null) params['token'] = token!;
    final uri = Uri.parse('$baseUrl/$file').replace(queryParameters: params);
    return _send(() => http.get(uri, headers: _headers()));
  }

  /// POST e.g. Api.post('auth.php', 'login', {...})
  static Future<dynamic> post(String file, String action,
      [Map<String, dynamic> body = const {}]) {
    final uri = Uri.parse('$baseUrl/$file')
        .replace(queryParameters: {'action': action});
    final data = <String, dynamic>{...body};
    if (token != null) data['token'] = token;
    return _send(
        () => http.post(uri, headers: _headers(), body: jsonEncode(data)));
  }

  static Future<dynamic> _send(Future<http.Response> Function() fn) async {
    http.Response res;
    try {
      res = await fn().timeout(const Duration(seconds: 25));
    } on SocketException {
      throw ApiException('No internet connection');
    } on TimeoutException {
      throw ApiException('Server is taking too long. Please try again.');
    } on http.ClientException {
      throw ApiException('No internet connection');
    }

    Map<String, dynamic> j;
    try {
      j = Map<String, dynamic>.from(jsonDecode(res.body) as Map);
    } catch (_) {
      throw ApiException('Server error (${res.statusCode})', res.statusCode);
    }

    if (res.statusCode == 401) {
      await saveToken(null);
      onUnauthorized?.call();
    }
    if (j['status'] == true) return j['data'];
    throw ApiException(
        (j['message'] ?? 'Something went wrong').toString(), res.statusCode);
  }
}
