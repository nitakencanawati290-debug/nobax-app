import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

/// Origin tetap supaya localStorage (login) tidak hilang walau link server berubah.
const _origin = 'https://app.nobax.local/';

class NobaxWebView extends StatefulWidget {
  final String configUrl;
  const NobaxWebView({super.key, required this.configUrl});

  @override
  State<NobaxWebView> createState() => _NobaxWebViewState();
}

class _NobaxWebViewState extends State<NobaxWebView> {
  WebViewController? _c;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    try {
      await [Permission.camera, Permission.microphone, Permission.notification]
          .request();
    } catch (_) {}
    var html = await rootBundle.loadString('assets/nobax.html');
    html = html.replaceAll('__NBX_CONFIG__', widget.configUrl);

    final c = WebViewController(
      onPermissionRequest: (request) => request.grant(),
    )
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.black)
      ..addJavaScriptChannel('NobaxExit',
          onMessageReceived: (_) => SystemNavigator.pop())
      ..setNavigationDelegate(NavigationDelegate(
        onNavigationRequest: (req) {
          final u = req.url;
          if (u.startsWith(_origin) || u.startsWith('about:') || u.startsWith('data:')) {
            return NavigationDecision.navigate;
          }
          // tautan luar & unduhan dibuka di browser
          launchUrl(Uri.parse(u), mode: LaunchMode.externalApplication);
          return NavigationDecision.prevent;
        },
      ));

    final p = c.platform;
    if (p is AndroidWebViewController) {
      await p.setMediaPlaybackRequiresUserGesture(false);
      // Tanpa ini tombol "ganti foto"/kirim berkas tidak membuka pemilih file di WebView
      await p.setOnShowFileSelector(_pickFiles);
    }
    await c.loadHtmlString(html, baseUrl: _origin);
    if (mounted) setState(() => _c = c);
  }

  Future<List<String>> _pickFiles(FileSelectorParams params) async {
    try {
      final types = params.acceptTypes
          .expand((e) => e.split(','))
          .map((e) => e.trim().toLowerCase())
          .where((e) => e.isNotEmpty)
          .toList();
      var t = FileType.any;
      if (types.isNotEmpty && types.every((e) => e.startsWith('video/'))) {
        t = FileType.video;
      } else if (types.isNotEmpty && types.every((e) => e.startsWith('image/'))) {
        t = FileType.image;
      } else if (types.isNotEmpty &&
          types.every((e) => e.startsWith('image/') || e.startsWith('video/'))) {
        t = FileType.media;
      }
      final res = await FilePicker.platform.pickFiles(
        type: t,
        allowMultiple: params.mode == FileSelectorMode.openMultiple,
      );
      if (res == null) return <String>[];
      return res.files
          .where((f) => f.path != null)
          .map((f) => Uri.file(f.path!).toString())
          .toList();
    } catch (_) {
      return <String>[];
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final w = _c;
        if (w != null && await w.canGoBack()) {
          await w.goBack();
        } else {
          SystemNavigator.pop();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: c == null
              ? const Center(child: CircularProgressIndicator())
              : WebViewWidget(controller: c),
        ),
      ),
    );
  }
}
