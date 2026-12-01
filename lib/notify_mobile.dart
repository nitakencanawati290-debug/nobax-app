import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Notifikasi native: layanan latar belakang membaca /api/poll milik server
/// lalu menampilkan notifikasi pesan / panggilan / acak.
typedef OpenHook = void Function(String payload);

OpenHook? notifyOpenHook;
String? notifyLaunchPayload;

final FlutterLocalNotificationsPlugin _fln = FlutterLocalNotificationsPlugin();

const _chMsg = AndroidNotificationChannel('nobax_msg', 'Pesan',
    description: 'Pesan masuk', importance: Importance.high);
const _chCall = AndroidNotificationChannel('nobax_call', 'Panggilan',
    description: 'Panggilan masuk', importance: Importance.max);
const _chSvc = AndroidNotificationChannel('nobax_svc', 'Layanan Nobax',
    description: 'Menjaga koneksi notifikasi', importance: Importance.low);

bool get _android => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

Future<void> _initPlugin({bool main = false}) async {
  await _fln.initialize(
    const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    ),
    onDidReceiveNotificationResponse: main
        ? (NotificationResponse r) {
            final p = r.payload;
            if (p != null) notifyOpenHook?.call(p);
          }
        : null,
  );
}

Future<void> initNotify() async {
  if (!_android) return;
  await _initPlugin(main: true);
  final a = _fln.resolvePlatformSpecificImplementation<
      AndroidFlutterLocalNotificationsPlugin>();
  await a?.createNotificationChannel(_chMsg);
  await a?.createNotificationChannel(_chCall);
  await a?.createNotificationChannel(_chSvc);
  await a?.requestNotificationsPermission();
  final d = await _fln.getNotificationAppLaunchDetails();
  if (d?.didNotificationLaunchApp == true) {
    notifyLaunchPayload = d?.notificationResponse?.payload;
  }
  await FlutterBackgroundService().configure(
    androidConfiguration: AndroidConfiguration(
      onStart: onNotifyServiceStart,
      autoStart: false,
      isForegroundMode: true,
      notificationChannelId: 'nobax_svc',
      initialNotificationTitle: 'Nobax',
      initialNotificationContent: 'Terhubung untuk notifikasi',
      foregroundServiceNotificationId: 888,
    ),
    iosConfiguration: IosConfiguration(autoStart: false),
  );
  final p = await SharedPreferences.getInstance();
  if ((p.getString('nb_tok') ?? '').isNotEmpty) await _startService();
}

Future<void> _startService() async {
  if (!_android) return;
  final s = FlutterBackgroundService();
  if (!await s.isRunning()) await s.startService();
}

Future<void> _stopService() async {
  if (!_android) return;
  final s = FlutterBackgroundService();
  if (await s.isRunning()) s.invoke('stop');
}

Future<void> setNotifyAuth(String token, String base) async {
  final p = await SharedPreferences.getInstance();
  await p.setString('nb_tok', token);
  await p.setString('nb_base', base);
  if (token.isEmpty) {
    await _stopService();
  } else {
    await _startService();
  }
}

Future<void> setNotifyForeground(bool fg) async {
  final p = await SharedPreferences.getInstance();
  await p.setBool('nb_fg', fg);
}

@pragma('vm:entry-point')
Future<void> onNotifyServiceStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();
  await _initPlugin();
  service.on('stop').listen((_) => service.stopSelf());
  var last = -1;
  var key = '';
  Timer.periodic(const Duration(seconds: 3), (_) async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.reload();
      final tok = p.getString('nb_tok') ?? '';
      final base = p.getString('nb_base') ?? '';
      if (tok.isEmpty || base.isEmpty) return;
      if (key != tok + base) {
        key = tok + base;
        last = -1;
      }
      final fg = p.getBool('nb_fg') ?? false;
      final r = await http.get(
        Uri.parse('$base/api/poll?after=${last < 0 ? 999999999 : last}'),
        headers: {'x-token': tok, 'x-native': '1'},
      ).timeout(const Duration(seconds: 10));
      if (r.statusCode != 200) return;
      final j = jsonDecode(r.body) as Map<String, dynamic>;
      if (j['reset'] == true) {
        last = (j['seq'] as num).toInt();
        return;
      }
      for (final e in (j['list'] as List)) {
        final m = Map<String, dynamic>.from(e as Map);
        final s = (m['s'] as num).toInt();
        if (s > last) last = s;
        if (m['ev'] == 'note') {
          await _show(Map<String, dynamic>.from(m['d'] as Map), fg);
        }
      }
    } catch (_) {}
  });
}

Future<void> _show(Map<String, dynamic> d, bool fg) async {
  final t = d['t'];
  final age = (d['_age'] as num?)?.toInt() ?? 0;
  final title = (d['title'] ?? 'Nobax').toString();
  final body = (d['body'] ?? '').toString();
  if (t == 'callend') {
    await _fln.cancel(777);
    return;
  }
  if (fg) return; // aplikasi sedang dibuka
  if (t == 'call') {
    if (age > 45000) return;
    await _fln.show(
      777,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          'nobax_call',
          'Panggilan',
          channelDescription: 'Panggilan masuk',
          importance: Importance.max,
          priority: Priority.max,
          category: AndroidNotificationCategory.call,
          fullScreenIntent: true,
          timeoutAfter: 45000,
          autoCancel: true,
          vibrationPattern: Int64List.fromList([0, 500, 300, 500, 300, 500]),
        ),
      ),
      payload: jsonEncode({'call': d['from']}),
    );
    return;
  }
  if (age > 600000) return;
  final id = (d['tag'] ?? 'x').toString().hashCode & 0x7fffffff;
  await _fln.show(
    id,
    title,
    body,
    NotificationDetails(
      android: AndroidNotificationDetails(
        'nobax_msg',
        'Pesan',
        channelDescription: 'Pesan masuk',
        importance: Importance.high,
        priority: Priority.high,
        styleInformation: BigTextStyleInformation(body),
      ),
    ),
    payload: jsonEncode({'chat': d['chat']}),
  );
}
