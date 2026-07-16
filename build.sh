#!/bin/bash
set -e

echo ">>> Installing Flutter 3.44.1"
if [ ! -d "_flutter" ]; then
  git clone https://github.com/flutter/flutter.git --depth 1 --branch 3.44.1 _flutter
fi
export PATH="$PATH:$(pwd)/_flutter/bin"
flutter config --enable-web

echo ">>> Generating firebase_options.dart"
cat > lib/firebase_options.dart << 'DART'
// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android: return android;
      case TargetPlatform.iOS: return ios;
      case TargetPlatform.macOS: return macos;
      case TargetPlatform.windows: return windows;
      default: throw UnsupportedError('Unsupported platform');
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyAZ_E9-0bKjsrQgw0D6HfoqZZ9wIL_Hkio',
    appId: '1:71672739115:web:1f443e1ba546f91189016e',
    messagingSenderId: '71672739115',
    projectId: 'get-together-2af83',
    authDomain: 'get-together-2af83.firebaseapp.com',
    storageBucket: 'get-together-2af83.firebasestorage.app',
    measurementId: 'G-QXS51GERJV',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAtjyMK6av_AVho8TBjuAKwf7XpdzMVFC0',
    appId: '1:71672739115:android:2173a09854257c5589016e',
    messagingSenderId: '71672739115',
    projectId: 'get-together-2af83',
    storageBucket: 'get-together-2af83.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyCWEo8k-0Ztq1wmfE69fbAx1d1RVq-FYPk',
    appId: '1:71672739115:ios:0171adceed7a087f89016e',
    messagingSenderId: '71672739115',
    projectId: 'get-together-2af83',
    storageBucket: 'get-together-2af83.firebasestorage.app',
    iosBundleId: 'com.example.evermoor',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyCWEo8k-0Ztq1wmfE69fbAx1d1RVq-FYPk',
    appId: '1:71672739115:ios:0171adceed7a087f89016e',
    messagingSenderId: '71672739115',
    projectId: 'get-together-2af83',
    storageBucket: 'get-together-2af83.firebasestorage.app',
    iosBundleId: 'com.example.evermoor',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyAZ_E9-0bKjsrQgw0D6HfoqZZ9wIL_Hkio',
    appId: '1:71672739115:web:9d24db65da9276d689016e',
    messagingSenderId: '71672739115',
    projectId: 'get-together-2af83',
    authDomain: 'get-together-2af83.firebaseapp.com',
    storageBucket: 'get-together-2af83.firebasestorage.app',
    measurementId: 'G-YBJY76JCWL',
  );
}
DART

echo ">>> Generating secrets.dart"
mkdir -p lib/core/constants
cat > lib/core/constants/secrets.dart << 'DART'
class Secrets {
  Secrets._();
  static const String cloudinaryCloudName = 'yax2bevg';
  static const String cloudinaryUploadPreset = 'evermoor_unsigned';
}
DART

echo ">>> Getting dependencies"
flutter pub get

echo ">>> Building web"
flutter build web --release

echo ">>> Done"
