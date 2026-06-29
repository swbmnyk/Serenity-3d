import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiClient {
  static void Function()? onUnauthorized;

  static Future<Map<String, String>> _getHeaders(Map<String, String>? baseHeaders) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt_token') ?? '';
    final headers = baseHeaders != null ? Map<String, String>.from(baseHeaders) : <String, String>{};

    if (token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }

    return headers;
  }

  static void _checkUnauthorized(http.Response response) {
    if (response.statusCode == 401) {
      onUnauthorized?.call();
    }
  }

  static Future<http.Response> get(Uri url, {Map<String, String>? headers}) async {
    final mergedHeaders = await _getHeaders(headers);
    final response = await http.get(url, headers: mergedHeaders);
    _checkUnauthorized(response);
    return response;
  }

  static Future<http.Response> post(Uri url, {Map<String, String>? headers, Object? body, Encoding? encoding}) async {
    final mergedHeaders = await _getHeaders(headers);
    if (body != null && !mergedHeaders.containsKey('Content-Type')) {
      mergedHeaders['Content-Type'] = 'application/json';
    }
    final response = await http.post(url, headers: mergedHeaders, body: body, encoding: encoding);
    _checkUnauthorized(response);
    return response;
  }

  static Future<http.Response> put(Uri url, {Map<String, String>? headers, Object? body, Encoding? encoding}) async {
    final mergedHeaders = await _getHeaders(headers);
    if (body != null && !mergedHeaders.containsKey('Content-Type')) {
      mergedHeaders['Content-Type'] = 'application/json';
    }
    final response = await http.put(url, headers: mergedHeaders, body: body, encoding: encoding);
    _checkUnauthorized(response);
    return response;
  }

  static Future<http.Response> delete(Uri url, {Map<String, String>? headers, Object? body, Encoding? encoding}) async {
    final mergedHeaders = await _getHeaders(headers);
    if (body != null && !mergedHeaders.containsKey('Content-Type')) {
      mergedHeaders['Content-Type'] = 'application/json';
    }
    final response = await http.delete(url, headers: mergedHeaders, body: body, encoding: encoding);
    _checkUnauthorized(response);
    return response;
  }
}
