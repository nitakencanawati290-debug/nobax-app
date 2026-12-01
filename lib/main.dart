import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import 'webview_stub.dart' if (dart.library.io) 'webview_mobile.dart';

/// Alamat file config (raw GitHub) berisi {"url": "https://xxxx.trycloudflare.com"}.
/// Isi lewat: flutter build apk --dart-define=CONFIG_URL=https://raw.githubusercontent.com/USER/REPO/main/server.json
const kConfigUrl = String.fromEnvironment('CONFIG_URL', defaultValue: '');

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const NobaxApp());
}

bool get _hasWebView {
  if (kIsWeb) return false;
  return defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.macOS;
}

class NobaxApp extends StatelessWidget {
  const NobaxApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Nobax',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: Colors.black,
        colorScheme: const ColorScheme.dark(primary: Colors.white),
        useMaterial3: true,
      ),
      home: _hasWebView
          ? const NobaxWebView(configUrl: kConfigUrl)
          : const ServerGate(),
    );
  }
}

/// Layar cadangan untuk Web / Windows / Linux (tanpa WebView):
/// mencari link server lalu membukanya di browser.
class ServerGate extends StatefulWidget {
  const ServerGate({super.key});

  @override
  State<ServerGate> createState() => _ServerGateState();
}

class _ServerGateState extends State<ServerGate> {
  final _input = TextEditingController();
  String? _url;
  String _status = 'Mencari server...';

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  String _parse(String v) {
    v = v.trim();
    if (v.toUpperCase().startsWith('NBX.')) {
      final c = v.substring(4).trim();
      if (!c.startsWith('aHR0') && RegExp(r'^[A-Za-z0-9-]{6,}$').hasMatch(c)) {
        return 'https://${c.toLowerCase()}.trycloudflare.com';
      }
      try {
        v = utf8.decode(base64Url.decode(base64Url.normalize(v.substring(4))));
      } catch (_) {
        return '';
      }
    }
    if (!v.startsWith('http')) v = 'https://$v';
    final u = Uri.tryParse(v);
    return (u == null || u.host.isEmpty) ? '' : u.origin;
  }

  Future<void> _resolve() async {
    if (kConfigUrl.isEmpty) {
      setState(() => _status = 'Masukkan link atau token server.');
      return;
    }
    try {
      final sep = kConfigUrl.contains('?') ? '&' : '?';
      final r = await http
          .get(Uri.parse('$kConfigUrl${sep}t=${DateTime.now().millisecondsSinceEpoch}'))
          .timeout(const Duration(seconds: 10));
      final j = jsonDecode(r.body) as Map<String, dynamic>;
      final u = _parse('${j['url']}');
      if (u.isNotEmpty) {
        setState(() {
          _url = u;
          _status = 'Server ditemukan';
        });
        return;
      }
    } catch (_) {}
    setState(() => _status = 'Server tidak ditemukan. Masukkan link/token manual.');
  }

  Future<void> _open(String url) async {
    await launchUrl(Uri.parse(url),
        webOnlyWindowName: '_self', mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Nobax',
                    style: TextStyle(fontSize: 34, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text(_status, textAlign: TextAlign.center),
                const SizedBox(height: 20),
                if (_url != null)
                  FilledButton(
                    onPressed: () => _open(_url!),
                    child: const Text('Buka Nobax'),
                  ),
                const SizedBox(height: 16),
                TextField(
                  controller: _input,
                  decoration: const InputDecoration(
                    hintText: 'https://xxxx.trycloudflare.com atau NBX.xxxx',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: () {
                    final u = _parse(_input.text);
                    if (u.isEmpty) {
                      setState(() => _status = 'Link/token tidak valid');
                    } else {
                      _open(u);
                    }
                  },
                  child: const Text('Sambungkan'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
