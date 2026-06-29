import 'dart:convert';
import 'package:http/http.dart' as http;

class AdminService {
  static const String baseUrl = "https://campus-helper-backend-betaedition.onrender.com";
  static const Map<String, String> _headers = {"Content-Type": "application/json"};

  static Future<List<Map<String, dynamic>>> getReportedPosts() async {
    try {
      final response = await http.get(Uri.parse("$baseUrl/discussion/admin/reports"));
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        final List reports = decoded["reports"] ?? [];
        return reports.map<Map<String, dynamic>>((r) => Map<String, dynamic>.from(r)).toList();
      }
      return [];
    } catch (e) {
      throw Exception("Admin sync failed: $e");
    }
  }

  static Future<bool> masterDelete(String postId) async {
    final response = await http.post(
      Uri.parse("$baseUrl/discussion/admin/delete-post/$postId"),
      headers: _headers,
    );
    return response.statusCode == 200;
  }

  static Future<bool> resolveReports(String postId) async {
    final response = await http.post(
      Uri.parse("$baseUrl/discussion/admin/resolve-report/$postId"),
      headers: _headers,
    );
    return response.statusCode == 200;
  }

  static Future<List<Map<String, dynamic>>> getAllOrders() async {
    try {
      final response = await http.get(Uri.parse("$baseUrl/orders"));
      if (response.statusCode == 200) {
        return List<Map<String, dynamic>>.from(jsonDecode(response.body));
      }
      return [];
    } catch (e) {
      throw Exception("Order Hub sync failed: $e");
    }
  }

  static Future<bool> updateRefundStatus(String orderId, bool isRefunded) async {
    try {
      final response = await http.patch(
        Uri.parse("$baseUrl/order/$orderId/status"),
        headers: _headers,
        body: jsonEncode({"isRefunded": isRefunded}),
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  static Future<Map<String, dynamic>> getConfig() async {
    try {
      final response = await http.get(Uri.parse("$baseUrl/config"));
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return {"platformFee": 0, "deliveryFee": 0};
    } catch (e) {
      return {"platformFee": 0, "deliveryFee": 0};
    }
  }

  static Future<bool> updateConfig(int platformFee, int deliveryFee) async {
    try {
      final response = await http.patch(
        Uri.parse("$baseUrl/config"),
        headers: _headers,
        body: jsonEncode({
          "platformFee": platformFee,
          "deliveryFee": deliveryFee,
        }),
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }
}
