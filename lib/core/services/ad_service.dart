import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Manages Google Mobile Ads initialization and Interstitial ad lifecycle.
class AdService {
  /// Official Google AdMob test Interstitial Ad Unit ID for Android.
  /// Replace with your production Ad Unit ID before releasing.
  static const String androidInterstitialAdUnitId =
      'ca-app-pub-2353852958898810/6362404264';

  /// Official Google AdMob test Interstitial Ad Unit ID for iOS.
  /// Replace with your production Ad Unit ID before releasing.
  static const String iosInterstitialAdUnitId =
      'ca-app-pub-3940256099942544/4411468910';

  InterstitialAd? _interstitialAd;
  bool _initialized = false;
  bool _isLoading = false;

  bool get isSupportedPlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  bool get isInterstitialReady => _interstitialAd != null;

  String get interstitialAdUnitId {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return iosInterstitialAdUnitId;
    }
    return androidInterstitialAdUnitId;
  }

  /// Initializes the Google Mobile Ads SDK and preloads the first interstitial.
  Future<void> init() async {
    if (_initialized || !isSupportedPlatform) return;
    _initialized = true;

    try {
      await MobileAds.instance.initialize();
      loadInterstitialAd();
    } catch (e) {
      debugPrint('AdService init failed: $e');
    }
  }

  /// Preloads an interstitial ad so it is ready when the game ends.
  void loadInterstitialAd() {
    if (!isSupportedPlatform || _isLoading || _interstitialAd != null) return;
    _isLoading = true;

    try {
      InterstitialAd.load(
        adUnitId: interstitialAdUnitId,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (ad) {
            _interstitialAd = ad;
            _isLoading = false;
          },
          onAdFailedToLoad: (error) {
            debugPrint('InterstitialAd failed to load: $error');
            _interstitialAd = null;
            _isLoading = false;
          },
        ),
      );
    } catch (e) {
      debugPrint('InterstitialAd load threw: $e');
      _interstitialAd = null;
      _isLoading = false;
    }
  }

  /// Shows the preloaded interstitial ad if available, then preloads the next one.
  Future<void> showInterstitialAd({VoidCallback? onAdDismissed}) async {
    if (!isSupportedPlatform) {
      onAdDismissed?.call();
      return;
    }

    final ad = _interstitialAd;
    if (ad == null) {
      onAdDismissed?.call();
      loadInterstitialAd();
      return;
    }

    _interstitialAd = null;
    final completer = Completer<void>();

    void finish() {
      if (completer.isCompleted) return;
      completer.complete();
      onAdDismissed?.call();
      loadInterstitialAd();
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        finish();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('InterstitialAd failed to show: $error');
        ad.dispose();
        finish();
      },
    );

    try {
      await ad.show();
      await completer.future;
    } catch (e) {
      debugPrint('InterstitialAd show threw: $e');
      ad.dispose();
      finish();
    }
  }

  /// Releases any currently loaded ad instance.
  void dispose() {
    _interstitialAd?.dispose();
    _interstitialAd = null;
  }
}
