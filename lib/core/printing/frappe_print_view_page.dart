import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../features/auth/domain/entities/session_entity.dart';

Future<String?> showSalesInvoicePrintPreviewPage(
  BuildContext context, {
  required SessionEntity session,
  required String salesInvoiceId,
  String? printFormat,
  bool noLetterhead = false,
  String? languageCode,
}) async {
  try {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => FrappePrintViewPage(
          session: session,
          doctype: 'Sales Invoice',
          documentName: salesInvoiceId,
          printFormat: printFormat,
          noLetterhead: noLetterhead,
          languageCode: languageCode,
        ),
      ),
    );
    return null;
  } catch (_) {
    return 'Unable to open the print preview.';
  }
}

class FrappePrintViewPage extends StatefulWidget {
  const FrappePrintViewPage({
    super.key,
    required this.session,
    required this.doctype,
    required this.documentName,
    this.printFormat,
    this.noLetterhead = false,
    this.languageCode,
  });

  final SessionEntity session;
  final String doctype;
  final String documentName;
  final String? printFormat;
  final bool noLetterhead;
  final String? languageCode;

  @override
  State<FrappePrintViewPage> createState() => _FrappePrintViewPageState();
}

class _FrappePrintViewPageState extends State<FrappePrintViewPage> {
  late final Uri _previewUri = buildFrappePrintViewUri(
    baseUrl: widget.session.baseUrl,
    doctype: widget.doctype,
    documentName: widget.documentName,
    printFormat: widget.printFormat,
    noLetterhead: widget.noLetterhead,
    languageCode: widget.languageCode,
  );
  late final WebViewController _controller;
  final WebViewCookieManager _cookieManager = WebViewCookieManager();

  bool _isLoading = true;
  double _progress = 0;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) {
            if (!mounted) {
              return;
            }
            setState(() {
              _isLoading = true;
              _errorMessage = null;
            });
          },
          onProgress: (int progress) {
            if (!mounted) {
              return;
            }
            setState(() {
              _progress = progress / 100;
            });
          },
          onPageFinished: (_) {
            if (!mounted) {
              return;
            }
            setState(() {
              _isLoading = false;
              _progress = 1;
            });
          },
          onWebResourceError: (WebResourceError error) {
            if (!mounted) {
              return;
            }
            setState(() {
              _isLoading = false;
              _errorMessage = error.description.trim().isEmpty
                  ? 'Unable to load the print preview.'
                  : error.description.trim();
            });
          },
        ),
      );
    _loadPreview();
  }

  Future<void> _loadPreview() async {
    try {
      await _seedCookies();
      await _controller.loadRequest(
        _previewUri,
        headers: <String, String>{'Cookie': widget.session.cookieHeader},
      );
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isLoading = false;
        _errorMessage = 'Unable to load the print preview.';
      });
    }
  }

  Future<void> _seedCookies() async {
    final String domain = _previewUri.host.trim();
    if (domain.isEmpty) {
      return;
    }
    for (final MapEntry<String, String> cookie
        in parseCookieHeader(widget.session.cookieHeader).entries) {
      if (cookie.key.trim().isEmpty) {
        continue;
      }
      await _cookieManager.setCookie(
        WebViewCookie(
          name: cookie.key,
          value: cookie.value,
          domain: domain,
          path: '/',
        ),
      );
    }
  }

  Future<void> _openExternally() async {
    await launchUrl(_previewUri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Print Preview'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Open externally',
            onPressed: _openExternally,
            icon: const Icon(Icons.open_in_new_rounded),
          ),
          IconButton(
            tooltip: 'Reload',
            onPressed: _loadPreview,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Stack(
        children: <Widget>[
          if (_errorMessage == null) WebViewWidget(controller: _controller),
          if (_errorMessage != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _loadPreview,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ),
          if (_isLoading)
            Align(
              alignment: Alignment.topCenter,
              child: LinearProgressIndicator(value: _progress <= 0 ? null : _progress),
            ),
        ],
      ),
    );
  }
}

Uri buildFrappePrintViewUri({
  required String baseUrl,
  required String doctype,
  required String documentName,
  String? printFormat,
  bool noLetterhead = false,
  String? languageCode,
}) {
  final Uri baseUri = Uri.parse(baseUrl.trim());
  final String normalizedFormat = (printFormat ?? '').trim();
  final String normalizedLanguage = (languageCode ?? '').trim();

  return Uri(
    scheme: baseUri.scheme,
    userInfo: baseUri.userInfo,
    host: baseUri.host,
    port: baseUri.hasPort ? baseUri.port : null,
    path: '/printview',
    queryParameters: <String, String>{
      'doctype': doctype.trim(),
      'name': documentName.trim(),
      'trigger_print': '0',
      if (normalizedFormat.isNotEmpty) 'format': normalizedFormat,
      'no_letterhead': noLetterhead ? '1' : '0',
      if (noLetterhead) 'letterhead': 'No Letterhead',
      'settings': '[]',
      if (normalizedLanguage.isNotEmpty) '_lang': normalizedLanguage,
    },
  );
}

Map<String, String> parseCookieHeader(String cookieHeader) {
  final Map<String, String> values = <String, String>{};
  for (final String pair in cookieHeader.split(';')) {
    final String trimmed = pair.trim();
    if (trimmed.isEmpty || !trimmed.contains('=')) {
      continue;
    }
    final int separator = trimmed.indexOf('=');
    final String key = trimmed.substring(0, separator).trim();
    final String value = trimmed.substring(separator + 1).trim();
    if (key.isEmpty) {
      continue;
    }
    values[key] = value;
  }
  return values;
}
