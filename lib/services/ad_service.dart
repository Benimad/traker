import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:pocketflow/core/constants/app_constants.dart';
import 'package:pocketflow/core/utils/logger.dart';

/// Central AdMob controller.
///
/// Policy: ads never interrupt data entry. Interstitials are only shown
/// after every [AppConstants.actionsPerInterstitial] completed actions and
/// respect a cooldown. Rewarded ads unlock premium perks.
class AdService {
  AdService._();

  static final AdService instance = AdService._();

  InterstitialAd? _interstitialAd;
  RewardedAd? _rewardedAd;
  int _actionCount = 0;
  DateTime? _lastInterstitialShown;
  bool _initialized = false;

  /// Ads are only supported on mobile platforms.
  static bool get isSupported =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  Future<void> init() async {
    if (!isSupported || _initialized) return;
    _initialized = true;
    try {
      await MobileAds.instance.initialize();
      _loadInterstitial();
      _loadRewarded();
    } catch (e) {
      Logger.log('Ad init failed', e);
    }
  }

  /// Creates a banner ad; the caller owns and must dispose it.
  BannerAd createBannerAd({void Function(Ad)? onLoaded, void Function()? onFailed}) {
    return BannerAd(
      adUnitId: AppConstants.bannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: onLoaded ?? (_) {},
        onAdFailedToLoad: (ad, error) {
          Logger.log('Banner failed to load', error);
          ad.dispose();
          onFailed?.call();
        },
      ),
    );
  }

  void _loadInterstitial() {
    if (!isSupported) return;
    InterstitialAd.load(
      adUnitId: AppConstants.interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => _interstitialAd = ad,
        onAdFailedToLoad: (error) {
          Logger.log('Interstitial failed to load', error);
          _interstitialAd = null;
        },
      ),
    );
  }

  /// Records a completed user action (save, export, goal created...).
  /// Occasionally shows an interstitial — never after every action.
  void recordAction() {
    if (!isSupported) return;
    _actionCount++;
    if (_actionCount < AppConstants.actionsPerInterstitial) return;

    final last = _lastInterstitialShown;
    final cooledDown = last == null ||
        DateTime.now().difference(last) > AppConstants.interstitialCooldown;
    final ad = _interstitialAd;
    if (ad == null || !cooledDown) return;

    _actionCount = 0;
    _lastInterstitialShown = DateTime.now();
    _interstitialAd = null;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _loadInterstitial();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        _loadInterstitial();
      },
    );
    ad.show();
  }

  void _loadRewarded() {
    if (!isSupported) return;
    RewardedAd.load(
      adUnitId: AppConstants.rewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) => _rewardedAd = ad,
        onAdFailedToLoad: (error) {
          Logger.log('Rewarded failed to load', error);
          _rewardedAd = null;
        },
      ),
    );
  }

  bool get isRewardedReady => _rewardedAd != null;

  /// Shows a rewarded ad. Calls [onReward] when the user earns the reward.
  /// Returns false when no ad is ready (callers should offer a retry).
  bool showRewarded({required VoidCallback onReward}) {
    final ad = _rewardedAd;
    if (!isSupported || ad == null) return false;
    _rewardedAd = null;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _loadRewarded();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        _loadRewarded();
      },
    );
    ad.show(onUserEarnedReward: (_, _) => onReward());
    return true;
  }
}
