#!/usr/bin/env bash
# Menambah izin kamera/mikrofon/internet ke folder platform hasil `flutter create`.
set -e
if [ -f android/app/src/main/AndroidManifest.xml ]; then
  M=android/app/src/main/AndroidManifest.xml
  for P in INTERNET CAMERA RECORD_AUDIO MODIFY_AUDIO_SETTINGS POST_NOTIFICATIONS READ_MEDIA_IMAGES READ_MEDIA_VIDEO; do
    grep -q "android.permission.$P" $M || sed -i "s#<application#<uses-permission android:name=\"android.permission.$P\"/>\n    <application#" $M
  done
  sed -i 's#android:label="[^"]*"#android:label="Nobax"#' $M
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
  /usr/libexec/PlistBuddy -c "Set :CFBundleDisplayName Nobax" $I 2>/dev/null || /usr/libexec/PlistBuddy -c "Add :CFBundleDisplayName string Nobax" $I 2>/dev/null || true
  /usr/libexec/PlistBuddy -c "Set :CFBundleName Nobax" $I 2>/dev/null || true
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
