#!/usr/bin/env bash
# Menambah izin kamera/mikrofon/internet ke folder platform hasil `flutter create`.
set -e
if [ -f android/app/src/main/AndroidManifest.xml ]; then
  M=android/app/src/main/AndroidManifest.xml
  for P in INTERNET CAMERA RECORD_AUDIO MODIFY_AUDIO_SETTINGS POST_NOTIFICATIONS READ_MEDIA_IMAGES READ_MEDIA_VIDEO; do
    grep -q "android.permission.$P" $M || sed -i "s#<application#<uses-permission android:name=\"android.permission.$P\"/>\n    <application#" $M
  done
  sed -i 's#android:label="[^"]*"#android:label="Nobax AI"#' $M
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
