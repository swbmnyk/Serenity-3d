import 'dart:convert';
import 'package:http/http.dart' as http;

class EventService {
  static const String baseUrl = 'https://campus-helper-backend-betaedition.onrender.com';

  static Future<List<Map<String, dynamic>>> getEvents() async {
    try {
      final resp = await http.get(Uri.parse('$baseUrl/events'));
      if (resp.statusCode == 200) {
        return List<Map<String, dynamic>>.from(jsonDecode(resp.body));
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  static Future<bool> createEvent(Map<String, dynamic> payload) async {
    try {
      final resp = await http.post(
        Uri.parse('$baseUrl/events'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );
      return resp.statusCode == 201;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> reorderEvents(List<Map<String, dynamic>> orders) async {
    try {
      final resp = await http.post(
        Uri.parse('$baseUrl/events/reorder'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'orders': orders}),
      );
      return resp.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> updateEvent(String id, Map<String, dynamic> payload) async {
    try {
      final resp = await http.put(
        Uri.parse('$baseUrl/events/$id'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );
      return resp.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> deleteEvent(String id) async {
    try {
      final resp = await http.delete(Uri.parse('$baseUrl/events/$id'));
      return resp.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
