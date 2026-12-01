import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Alamat API. Bisa diganti saat build: --dart-define=API_URL=http://192.168.1.10:8000/api
String get apiBaseUrl {
  const fromEnv = String.fromEnvironment('API_URL');
  if (fromEnv.isNotEmpty) return fromEnv;
  if (kIsWeb) return 'http://127.0.0.1:8000/api';
  if (defaultTargetPlatform == TargetPlatform.android) return 'http://10.0.2.2:8000/api';
  return 'http://127.0.0.1:8000/api';
}

class ApiException implements Exception {
  final String message;
  final int status;
  ApiException(this.message, this.status);
  @override
  String toString() => message;
}

class ApiClient {
  ApiClient._();
  static final ApiClient instance = ApiClient._();

  String? token;
  VoidCallback? onUnauthorized;

  Map<String, String> get _headers => {
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  Uri _uri(String path, [Map<String, dynamic>? query]) {
    final q = query?.map((k, v) => MapEntry(k, '$v'))?..removeWhere((k, v) => v == 'null' || v.isEmpty);
    return Uri.parse('$apiBaseUrl$path').replace(queryParameters: (q == null || q.isEmpty) ? null : q);
  }

  Future<dynamic> get(String path, [Map<String, dynamic>? query]) async =>
      _handle(await _send(() => http.get(_uri(path, query), headers: _headers)));

  Future<dynamic> post(String path, [Map<String, dynamic>? body]) async => _handle(await _send(() =>
      http.post(_uri(path), headers: {..._headers, 'Content-Type': 'application/json'}, body: jsonEncode(body ?? {}))));

  Future<dynamic> put(String path, [Map<String, dynamic>? body]) async => _handle(await _send(() =>
      http.put(_uri(path), headers: {..._headers, 'Content-Type': 'application/json'}, body: jsonEncode(body ?? {}))));

  Future<dynamic> delete(String path) async => _handle(await _send(() => http.delete(_uri(path), headers: _headers)));

  /// Kirim form multipart (untuk unggah gambar).
  Future<dynamic> multipart(String path, Map<String, String> fields,
      {String? fileField, Uint8List? fileBytes, String? fileName}) async {
    final req = http.MultipartRequest('POST', _uri(path))
      ..headers.addAll(_headers)
      ..fields.addAll(fields);
    if (fileField != null && fileBytes != null) {
      req.files.add(http.MultipartFile.fromBytes(fileField, fileBytes, filename: fileName ?? 'gambar.jpg'));
    }
    final streamed = await _send(() => req.send());
    return _handle(await http.Response.fromStream(streamed));
  }

  /// Unduh berkas (PDF/Excel) sebagai bytes.
  Future<Uint8List> bytes(String path, [Map<String, dynamic>? query]) async {
    final res = await _send(() => http.get(_uri(path, query), headers: _headers));
    if (res.statusCode >= 400) _handle(res);
    return res.bodyBytes;
  }

  Future<T> _send<T>(Future<T> Function() fn) async {
    try {
      return await fn().timeout(const Duration(seconds: 30));
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Tidak dapat terhubung ke server. Periksa koneksi internet.', 0);
    }
  }

  dynamic _handle(http.Response res) {
    dynamic body;
    try {
      body = res.body.isEmpty ? null : jsonDecode(res.body);
    } catch (_) {
      body = null;
    }
    if (res.statusCode >= 200 && res.statusCode < 300) return body;
    if (res.statusCode == 401) {
      onUnauthorized?.call();
      throw ApiException('Sesi berakhir. Silakan masuk lagi.', 401);
    }
    String msg = 'Terjadi kesalahan (${res.statusCode}).';
    if (body is Map) {
      final errors = body['errors'];
      if (errors is Map && errors.isNotEmpty) {
        final first = errors.values.first;
        msg = first is List && first.isNotEmpty ? '${first.first}' : '$first';
      } else if (body['message'] != null) {
        msg = '${body['message']}';
      }
    }
    if (res.statusCode == 429) msg = 'Terlalu banyak percobaan. Coba lagi sebentar.';
    throw ApiException(msg, res.statusCode);
  }
}
