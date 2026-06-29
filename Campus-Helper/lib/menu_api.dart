import './utils/api_client.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class MenuApi {

  static const String _baseUrl = 'https://campus-helper-backend-betaedition.onrender.com/menu';

  static Future<List<dynamic>> fetchMenu(String canteenId) async {
    final url = '$_baseUrl/$canteenId';

    try {
      final response = await ApiClient.get(Uri.parse(url));

      if (response.statusCode != 200) {
        throw Exception('Menu HTTP ${response.statusCode}');
      }

      final decoded = jsonDecode(response.body);

      if (decoded is! Map || !decoded.containsKey('sections')) {
        throw const FormatException('Invalid menu JSON structure');
      }

      return List<dynamic>.from(decoded['sections']);
    } catch (e) {
      throw Exception('fetchMenu($canteenId) failed → $e');
    }
  }

  static Future<List<dynamic>> fetchCanteens() async {
    final url = '$_baseUrl/canteens';

    try {
      final response = await ApiClient.get(Uri.parse(url));

      if (response.statusCode != 200) {
        throw Exception('Canteens HTTP ${response.statusCode}');
      }

      final decoded = jsonDecode(response.body);

      if (decoded is! Map || !decoded.containsKey('canteens')) {
        throw const FormatException('Invalid canteens JSON structure');
      }

      return List<dynamic>.from(decoded['canteens']);
    } catch (e) {
      throw Exception('fetchCanteens() failed → $e');
    }
  }
}
