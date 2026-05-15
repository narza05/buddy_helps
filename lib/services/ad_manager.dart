import 'dart:developer' as developer;
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../config.dart';

class AdManager {
  /// Initialize the Mobile Ads SDK. Call this once during app startup.
  /// This will also update the request configuration with any test device
  /// ids defined in `config.dart` so your device receives test ads.
  static Future<InitializationStatus> initialize() async {
    try {
      if (ADMOB_TEST_DEVICE_IDS.isNotEmpty) {
        developer.log('AdManager: setting test device ids: $ADMOB_TEST_DEVICE_IDS', name: 'AdManager');
        await MobileAds.instance.updateRequestConfiguration(RequestConfiguration(
          testDeviceIds: ADMOB_TEST_DEVICE_IDS,
        ));
      }
    } catch (e, st) {
      developer.log('AdManager: failed to set request config: $e', name: 'AdManager', error: e, stackTrace: st);
    }

    final status = await MobileAds.instance.initialize();
    developer.log('AdManager: MobileAds initialized: $status', name: 'AdManager');
    return status;
  }

  /// Helper to return a sample/test app id for docs.
  static const String testAppIdAndroid = 'ca-app-pub-3940256099942544~3347511713';
}
