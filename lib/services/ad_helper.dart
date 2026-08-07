import 'package:flutter/foundation.dart';

class AdHelper {
  AdHelper._();

  static String get rewardedAdUnitId {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      return 'ca-app-pub-3940256099942544/1712485313';
    }
    return 'ca-app-pub-3940256099942544/5224354917';
  }
}
