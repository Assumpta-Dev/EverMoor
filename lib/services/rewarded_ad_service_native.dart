// Rewarded ads removed — app now uses Google Play Billing (in_app_purchase).
class RewardedAdService {
  bool get isAdReady => false;
  void load() {}
  void show({required void Function() onReward, void Function()? onDismissed}) {
    onDismissed?.call();
  }
  void dispose() {}
}
