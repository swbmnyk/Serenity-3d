import '../utils/api_client.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../auth_provider.dart';

class ChatService {
  static const String baseUrl = AuthProvider.baseUrl;

  static Future<List<dynamic>> getThreads(String username) async {
    final response = await ApiClient.get(Uri.parse("$baseUrl/chat/threads?username=$username"));
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to load chat threads');
    }
  }

  static Future<List<dynamic>> getMessages(String username, String otherUsername) async {
    final response = await ApiClient.get(Uri.parse("$baseUrl/chat/$otherUsername?username=$username"));
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to load messages');
    }
  }

  static Future<Map<String, dynamic>> sendMessage(String senderUsername, String receiverUsername, String text) async {
    final response = await ApiClient.post(
      Uri.parse("$baseUrl/chat/send"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "senderUsername": senderUsername,
        "receiverUsername": receiverUsername,
        "text": text,
      }),
    );

    if (response.statusCode == 201) {
      return jsonDecode(response.body);
    } else {
      final decoded = jsonDecode(response.body);
      throw Exception(decoded["error"] ?? 'Failed to send message');
    }
  }
  static Future<int> getUnreadCount(String username) async {
    try {
      final response = await ApiClient.get(Uri.parse("$baseUrl/chat/unread-count?username=$username"));
      if (response.statusCode == 200) {
        return jsonDecode(response.body)["unreadCount"] ?? 0;
      }
      return 0;
    } catch (_) {
      return 0;
    }
  }

  static Future<bool> checkUserExists(String username) async {
    try {
      final response = await ApiClient.get(Uri.parse("$baseUrl/user/exists?username=$username"));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data["exists"] == true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }
}
