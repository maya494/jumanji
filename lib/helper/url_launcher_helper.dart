import 'package:url_launcher/url_launcher.dart';

class UrlLauncherHelper {
  static Future<void> openInvoice(String url) async {
    final uri = Uri.parse(url);

    await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );
  }
}
