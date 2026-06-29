import 'dart:convert';
import 'package:http/http.dart' as http;

void main() async {
  try {
    var response = await http.get(Uri.parse('https://raw.githubusercontent.com/swabhiman-nayak/campus-helper-menu-backend/main/canteens.json'));
    print('Canteens Status Code: ${response.statusCode}');
    print('Canteens Body preview: ${response.body.substring(0, 50)}');
  } catch (e) {
    print('Canteens error: $e');
  }

  try {
    var response = await http.get(Uri.parse('https://raw.githubusercontent.com/projanmejay/Database-Backend/main/index.json'));
    print('PYQ Status Code: ${response.statusCode}');
    print('PYQ Body preview: ${response.body.substring(0, 50)}');
  } catch (e) {
    print('PYQ error: $e');
  }
}
