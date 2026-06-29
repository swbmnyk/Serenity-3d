import '../utils/api_client.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class IndexService {

  static const String indexUrl =
      'https://cdn.jsdelivr.net/gh/projanmejay/Database-Backend@main/index.json';

  static Future<Map<String, dynamic>> fetchIndex() async {
    final response = await ApiClient.get(Uri.parse(indexUrl));

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to load index.json');
    }
  }
}
