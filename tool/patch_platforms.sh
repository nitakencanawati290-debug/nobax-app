#!/usr/bin/env bash
# Menambah izin kamera/mikrofon/internet ke folder platform hasil `flutter create`.
set -e
NAME=$(printf '%s' "${APP_NAME:-Nobax}" | tr -d '&|\\/"<>$`' | cut -c1-30)
[ -z "$NAME" ] && NAME=Nobax
if [ -f android/app/src/main/AndroidManifest.xml ]; then
  M=android/app/src/main/AndroidManifest.xml
  for P in INTERNET CAMERA RECORD_AUDIO MODIFY_AUDIO_SETTINGS POST_NOTIFICATIONS READ_MEDIA_IMAGES READ_MEDIA_VIDEO; do
    grep -q "android.permission.$P" $M || sed -i "s#<application#<uses-permission android:name=\"android.permission.$P\"/>\n    <application#" $M
  done
  sed -i "s|android:label=\"[^\"]*\"|android:label=\"$NAME\"|" $M
fi

# Ikon aplikasi (logo Nobax) langsung ke folder res
for D in mdpi hdpi xhdpi xxhdpi xxxhdpi; do
  if [ -d android/app/src/main/res/mipmap-$D ] && [ -f tool/icons/res/mipmap-$D/ic_launcher.png ]; then
    cp tool/icons/res/mipmap-$D/ic_launcher.png android/app/src/main/res/mipmap-$D/ic_launcher.png
  fi
done
# Jaringan Gradle lebih tahan error 429 / timeout
if [ -f android/gradle.properties ]; then
  cat >> android/gradle.properties <<'PROPS'

systemProp.org.gradle.internal.http.connectionTimeout=180000
systemProp.org.gradle.internal.http.socketTimeout=180000
org.gradle.internal.repository.max.retries=8
org.gradle.internal.repository.initial.backoff=2000
PROPS
fi

# Notifikasi native (layanan latar belakang) - lewati dengan NOTIF=0 (build lite)
if [ "${NOTIF:-1}" = "1" ] && [ -f android/app/src/main/AndroidManifest.xml ]; then
  M=android/app/src/main/AndroidManifest.xml
  for P in FOREGROUND_SERVICE FOREGROUND_SERVICE_DATA_SYNC WAKE_LOCK RECEIVE_BOOT_COMPLETED USE_FULL_SCREEN_INTENT VIBRATE; do
    grep -q "android.permission.$P" $M || sed -i "s#<application#<uses-permission android:name=\"android.permission.$P\"/>\n    <application#" $M
  done
  python3 - <<'PY'
import re,os
m='android/app/src/main/AndroidManifest.xml'
s=open(m).read()
if 'xmlns:tools' not in s:
    s=s.replace('<manifest ','<manifest xmlns:tools="http://schemas.android.com/tools" ',1)
if 'BackgroundService' not in s:
    s=s.replace('</application>','    <service android:name="id.flutter.flutter_background_service.BackgroundService" android:exported="true" android:foregroundServiceType="dataSync" tools:replace="android:exported,android:foregroundServiceType"/>\n    </application>',1)
open(m,'w').write(s)
for f in ('android/app/build.gradle.kts','android/app/build.gradle'):
    if not os.path.exists(f): continue
    t=open(f).read();kts=f.endswith('.kts')
    if 'coreLibraryDesugaring' in t: break
    t=re.sub(r'compileOptions\s*\{','compileOptions {\n        '+('isCoreLibraryDesugaringEnabled = true' if kts else 'coreLibraryDesugaringEnabled true'),t,1)
    t+=('\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")\n}\n' if kts else "\ndependencies {\n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'\n}\n")
    open(f,'w').write(t)
    break
PY
fi
# Matikan lintVital (bug lint pada plugin WebView di build release)
if [ -f android/build.gradle.kts ]; then
  cat >> android/build.gradle.kts <<'KTS'

subprojects {
    tasks.configureEach {
        if (name.startsWith("lintVital") || name.startsWith("lintAnalyze")) {
            enabled = false
        }
    }
}
KTS
elif [ -f android/build.gradle ]; then
  cat >> android/build.gradle <<'GRV'

subprojects {
    tasks.configureEach {
        if (name.startsWith('lintVital') || name.startsWith('lintAnalyze')) {
            enabled = false
        }
    }
}
GRV
fi
if [ -f ios/Runner/Info.plist ]; then
  I=ios/Runner/Info.plist
  add(){ /usr/libexec/PlistBuddy -c "Add :$1 string $2" $I 2>/dev/null || true; }
  /usr/libexec/PlistBuddy -c "Set :CFBundleDisplayName $NAME" $I 2>/dev/null || /usr/libexec/PlistBuddy -c "Add :CFBundleDisplayName string $NAME" $I 2>/dev/null || true
  /usr/libexec/PlistBuddy -c "Set :CFBundleName $NAME" $I 2>/dev/null || true
  add NSCameraUsageDescription "Dipakai untuk foto, video, dan panggilan video"
  add NSMicrophoneUsageDescription "Dipakai untuk voice note dan panggilan"
  add NSPhotoLibraryUsageDescription "Dipakai untuk mengirim foto dan video"
fi
for E in macos/Runner/DebugProfile.entitlements macos/Runner/Release.entitlements; do
  if [ -f $E ]; then
    for K in com.apple.security.network.client com.apple.security.device.camera com.apple.security.device.audio-input; do
      grep -q "$K" $E || sed -i.bak "s#</dict>#<key>$K</key><true/></dict>#" $E
    done
    rm -f $E.bak
  fi
done
echo "platform patched"
