import 'package:flutter/widgets.dart';

/// Stub untuk platform tanpa dart:io (Web).
class NobaxWebView extends StatelessWidget {
  final String configUrl;
  const NobaxWebView({super.key, required this.configUrl});

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
