import '../utils/api_client.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class NotificationService {
  static const String baseUrl =
      "https://campus-helper-backend-betaedition.onrender.com";

  static const Map<String, String> _headers = {
    "Content-Type": "application/json",
  };

  static Future<List<Map<String, dynamic>>> getNotifications(String email) async {
    try {
      final response = await ApiClient.get(
        Uri.parse("$baseUrl/notifications/$email"),
      );
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        final List items = decoded["notifications"] ?? [];
        return items.cast<Map<String, dynamic>>();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<int> getUnreadCount(String email) async {
    try {
      final response = await ApiClient.get(
        Uri.parse("$baseUrl/notifications/unread-count/$email"),
      );
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        return decoded["count"] ?? 0;
      }
      return 0;
    } catch (e) {
      return 0;
    }
  }

  static Future<void> markAllAsRead(String email) async {
    try {
      await ApiClient.post(
        Uri.parse("$baseUrl/notifications/mark-read/$email"),
        headers: _headers,
      );
    } catch (_) {}
  }

  static Future<void> markOneAsRead(String notificationId) async {
    try {
      await ApiClient.post(
        Uri.parse("$baseUrl/notifications/mark-one-read/$notificationId"),
        headers: _headers,
      );
    } catch (_) {}
  }
}
