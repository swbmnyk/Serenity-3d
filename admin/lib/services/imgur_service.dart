import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

class ImgurService {
  static const String baseUrl = 'https://campus-helper-backend-betaedition.onrender.com';

  static Future<({String? url, String? error})> uploadImage(File imageFile) async {
    try {
      final bytes = await imageFile.readAsBytes();
      final base64Image = base64Encode(bytes);

      final resp = await http.post(
        Uri.parse('$baseUrl/upload-image'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'base64': base64Image}),
      );

      if (resp.statusCode == 201) {
        final data = jsonDecode(resp.body);
        final url = data['url'] as String?;
        if (url != null) return (url: url, error: null);
      }

      return (url: null, error: 'Server returned ${resp.statusCode}: ${resp.body}');
    } catch (e) {
      return (url: null, error: e.toString());
    }
  }
}
