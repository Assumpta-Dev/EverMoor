import 'package:google_mobile_ads/google_mobile_ads.dart';

Future<void> initMobileAds() async {
  await MobileAds.instance.initialize();
}
