import 'dart:developer' as developer;
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../config.dart';

/// A small reusable Banner Ad widget that uses the provided ad unit id or falls
/// back to the test banner id defined in `config.dart`.
class BannerAdWidget extends StatefulWidget {
  final String? adUnitId;
  final AdSize adSize;
  const BannerAdWidget({super.key, this.adUnitId, this.adSize = AdSize.banner});

  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget> {
  BannerAd? _bannerAd;
  bool _isLoaded = false;
  AdSize? _computedSize;

  String get _adUnitId {
    if (widget.adUnitId != null && widget.adUnitId!.isNotEmpty) return widget.adUnitId!;
    return ADMOB_BANNER_UNIT_HOME; // fallback to default/test id
  }

  @override
  void initState() {
    super.initState();
    if (!ADMOB_ENABLED) {
      developer.log('BannerAd: ADMOB_ENABLED is false; skipping ad load', name: 'AdBanner');
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final width = MediaQuery.of(context).size.width.truncate();
      if (widget.adSize == AdSize.banner) {
        _computedSize = await AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(width);
      } else {
        _computedSize = widget.adSize;
      }

      final sizeToUse = _computedSize ?? widget.adSize;
      _bannerAd = BannerAd(
        adUnitId: _adUnitId,
        size: sizeToUse,
        request: const AdRequest(),
        listener: BannerAdListener(
          onAdLoaded: (ad) => setState(() => _isLoaded = true),
          onAdFailedToLoad: (ad, err) {
            developer.log('BannerAd failed to load: code=${err.code} message=${err.message}', name: 'AdBanner');
            ad.dispose();
          },
        ),
      )..load();
    });
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isLoaded || _bannerAd == null) return const SizedBox(height: 0);
    final height = _bannerAd!.size.height.toDouble();
    // Use an adaptive width container so the ad centers nicely.
    return SizedBox(
      width: double.infinity,
      height: height,
      child: AdWidget(ad: _bannerAd!),
    );
  }
}
