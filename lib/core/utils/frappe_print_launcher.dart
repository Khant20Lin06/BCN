import 'package:url_launcher/url_launcher.dart';

Future<String?> launchFrappeDefaultPrint({
  required String baseUrl,
  required String doctype,
  required String documentName,
}) async {
  final String normalizedBaseUrl = baseUrl.trim();
  final String normalizedDoctype = doctype.trim();
  final String normalizedDocumentName = documentName.trim();

  if (normalizedBaseUrl.isEmpty) {
    return 'Server URL is not configured.';
  }
  if (normalizedDoctype.isEmpty || normalizedDocumentName.isEmpty) {
    return 'Unable to print this document.';
  }

  final Uri baseUri = Uri.parse(normalizedBaseUrl);
  if (!baseUri.hasScheme || baseUri.host.trim().isEmpty) {
    return 'Server URL is not valid.';
  }

  final Uri printUri = Uri(
    scheme: baseUri.scheme,
    userInfo: baseUri.userInfo,
    host: baseUri.host,
    port: baseUri.hasPort ? baseUri.port : null,
    path: '/api/method/frappe.utils.print_format.download_pdf',
    queryParameters: <String, String>{
      'doctype': normalizedDoctype,
      'name': normalizedDocumentName,
      'no_letterhead': '0',
    },
  );

  final bool launched = await launchUrl(
    printUri,
    mode: LaunchMode.externalApplication,
  );
  if (!launched) {
    return 'Unable to open print preview.';
  }
  return null;
}
