import 'package:url_launcher/url_launcher.dart';

class UrlUtil {
  static Future<void> launchURL(String url) async {
    String cleanUrl = url.trim();
    if (!cleanUrl.startsWith('http://') && !cleanUrl.startsWith('https://')) {
      cleanUrl = 'https://$cleanUrl';
    }

    final Uri uri = Uri.parse(cleanUrl);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {

        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {

    }
  }
}
