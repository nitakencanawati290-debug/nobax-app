// Versi tanpa notifikasi native (dipakai di build "lite" dan platform non-Android).
typedef OpenHook = void Function(String payload);

OpenHook? notifyOpenHook;
String? notifyLaunchPayload;

Future<void> initNotify() async {}
Future<void> setNotifyAuth(String token, String base) async {}
Future<void> setNotifyForeground(bool fg) async {}
