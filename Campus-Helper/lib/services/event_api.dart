import '../utils/api_client.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class EventApi {
  static const String baseUrl = 'https://campus-helper-backend-betaedition.onrender.com';

  static Future<List<Map<String, dynamic>>> fetchUpcomingEvents() async {
    try {
      final resp = await ApiClient.get(Uri.parse('$baseUrl/events'));
      if (resp.statusCode == 200) {
        return List<Map<String, dynamic>>.from(jsonDecode(resp.body));
      }
      return [];
    } catch (_) {
      return [];
    }
  }
}
