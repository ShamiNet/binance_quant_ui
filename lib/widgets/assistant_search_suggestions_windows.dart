import 'dart:async';
import 'package:flutter/material.dart';
import 'package:webview_windows/webview_windows.dart';
import 'package:url_launcher/url_launcher.dart';

Future<void> openAssistantSource(String value) async {
  final uri = Uri.tryParse(value);
  if (uri == null || uri.scheme != 'https' || uri.host.isEmpty || uri.userInfo.isNotEmpty) return;
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}

/// Render Google's supplied Search Suggestions HTML unmodified, apart from the
/// outer document. No API credentials, chat bridge or app data enter this view.
class AssistantSearchSuggestions extends StatefulWidget {
  final String html;
  const AssistantSearchSuggestions({super.key, required this.html});
  @override
  State<AssistantSearchSuggestions> createState() => _AssistantSearchSuggestionsState();
}

class _AssistantSearchSuggestionsState extends State<AssistantSearchSuggestions> {
  final _controller = WebviewController();
  StreamSubscription<String>? _navigation;
  bool _ready = false;
  String? _error;
  bool _restoring = false;

  String get _document => '''<!doctype html><html><head>
<meta charset="utf-8"><meta http-equiv="Content-Security-Policy" content="default-src 'none'; style-src 'unsafe-inline'; img-src https: data:; script-src 'none'; base-uri 'none'; form-action 'none'">
</head><body style="margin:8px;background:#fff">${widget.html}</body></html>''';

  @override
  void initState() { super.initState(); _initialize(); }

  Future<void> _initialize() async {
    try {
      await _controller.initialize();
      if (!mounted) return;
      await _controller.setPopupWindowPolicy(WebviewPopupWindowPolicy.sameWindow);
      _navigation = _controller.url.listen((url) async {
        if (url != 'about:blank' && !_restoring) {
          _restoring = true;
          await _controller.stop();
          try { await openAssistantSource(url); } catch (_) {}
          if (mounted) await _controller.loadStringContent(_document);
          _restoring = false;
        }
      });
      await _controller.loadStringContent(_document);
      if (mounted) setState(() => _ready = true);
    } catch (_) {
      if (mounted) setState(() => _error = 'تعذر عرض اقتراحات Google. يلزم Microsoft Edge WebView2 Runtime.');
    }
  }

  @override
  void dispose() {
    _navigation?.cancel();
    unawaited(_disposeController());
    super.dispose();
  }

  Future<void> _disposeController() async {
    try { await _controller.dispose(); } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => SizedBox(height: 130,
    child: _error != null ? SelectableText(_error!) : _ready
      ? Webview(_controller) : const Center(child: CircularProgressIndicator()));
}
