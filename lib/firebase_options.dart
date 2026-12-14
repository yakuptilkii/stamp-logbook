import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Firebase CLI / FlutterFire (`slot-ddea5`) yapılandırması.
/// Android (`android/app/google-services.json`) ve iOS
/// (`ios/Runner/GoogleService-Info.plist`) yapılandırma dosyalarıyla uyumludur.
class DefaultFirebaseOptions {
  static bool isPlaceholderOptions(FirebaseOptions opts) =>
      opts.apiKey.isEmpty || opts.apiKey.contains('REPLACE_WITH_');

  static bool get isPlaceholder {
    if (kIsWeb) return true;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return isPlaceholderOptions(_android);
      case TargetPlatform.iOS:
        return isPlaceholderOptions(_ios);
      default:
        return true;
    }
  }

  static FirebaseOptions? get currentPlatformOrNull =>
      optionsForPlatform(defaultTargetPlatform, isWeb: kIsWeb);

  static FirebaseOptions? optionsForPlatform(
    TargetPlatform platform, {
    bool isWeb = false,
  }) {
    if (isWeb) return null;
    switch (platform) {
      case TargetPlatform.android:
        return isPlaceholderOptions(_android) ? null : _android;
      case TargetPlatform.iOS:
        return isPlaceholderOptions(_ios) ? null : _ios;
      default:
        return null;
    }
  }

  static const FirebaseOptions _android = FirebaseOptions(
    apiKey: 'AIzaSyBOswnbQvmf4hPoE1QnwrExqxsSGKOhlFs',
    appId: '1:487676215606:android:d4d3c2a36a9632878f3397',
    messagingSenderId: '487676215606',
    projectId: 'slot-ddea5',
    storageBucket: 'slot-ddea5.firebasestorage.app',
  );

  static const FirebaseOptions _ios = FirebaseOptions(
    apiKey: 'AIzaSyCVIsAzI-WUAlNky1tKti7TrPTTSz31G6s',
    appId: '1:487676215606:ios:143195e324749aca8f3397',
    messagingSenderId: '487676215606',
    projectId: 'slot-ddea5',
    storageBucket: 'slot-ddea5.firebasestorage.app',
    iosBundleId: 'app.stamplogbook',
  );
}
