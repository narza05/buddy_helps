import 'dart:async';
import 'dart:developer';
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../widgets/ad_banner.dart';
import '../config.dart';
import 'store_price_input.dart';
import 'login_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/user_service.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class LoadingScreen extends StatefulWidget {
  final String barcode;
  const LoadingScreen({super.key, required this.barcode});

  @override
  State<LoadingScreen> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen> {
  final List<String> _messages = [
    '🔍 Scanning global databases...',
    '📡 Connecting to 50+ retailers...',
    '🤖 AI price analysis in progress...',
    '💰 Calculating true market value...',
    '⚡ Almost there...'
  ];
  int _idx = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 700),
        (_) => setState(() => _idx = (_idx + 1) % _messages.length));
    _performLookup();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _performLookup() async {
    // Auth + scan-credit gating
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const LoginScreen()));
      return;
    }

    final uid = user.uid;
    int credits = await UserService.getScanCredits(uid);
    if (credits <= 0) {
      final wantWatch = await showModalBottomSheet<bool>(
          context: context,
          builder: (c) {
            return Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('You\'ve used all your free scans. Watch a short ad to get 3 more scans.'),
                const SizedBox(height: 12),
                Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                  TextButton(onPressed: () => Navigator.of(c).pop(false), child: const Text('Cancel')),
                  const SizedBox(width: 8),
                  ElevatedButton(onPressed: () => Navigator.of(c).pop(true), child: const Text('Watch Ad')),
                ])
              ]),
            );
          });

      if (wantWatch != true) {
        if (!mounted) return;
        Navigator.of(context).pop();
        return;
      }

      if (!ADMOB_ENABLED) {
        // Development mode: grant credits directly
        await UserService.addScanCredits(uid, 3);
      } else {
        // Load and show rewarded ad
        final Completer<bool> rewardCompleter = Completer<bool>();
        RewardedAd.load(
            adUnitId: ADMOB_REWARDED_UNIT,
            request: const AdRequest(),
            rewardedAdLoadCallback: RewardedAdLoadCallback(onAdLoaded: (ad) {
              ad.fullScreenContentCallback = FullScreenContentCallback(
                onAdDismissedFullScreenContent: (ad) {
                  if (!rewardCompleter.isCompleted) rewardCompleter.complete(false);
                  ad.dispose();
                },
                onAdFailedToShowFullScreenContent: (ad, err) {
                  if (!rewardCompleter.isCompleted) rewardCompleter.complete(false);
                  ad.dispose();
                },
              );
              ad.show(onUserEarnedReward: (AdWithoutView ad, RewardItem reward) {
                if (!rewardCompleter.isCompleted) rewardCompleter.complete(true);
              });
            }, onAdFailedToLoad: (err) {
              if (!rewardCompleter.isCompleted) rewardCompleter.complete(false);
            }));

        final rewarded = await rewardCompleter.future;
        if (!rewarded) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ad not available, try again later')));
          Navigator.of(context).pop();
          return;
        }

        await UserService.addScanCredits(uid, 3);
      }

      // Refresh credits variable
      credits = await UserService.getScanCredits(uid);
    }

    // Deduct a scan credit and continue
    await UserService.deductScanCredit(uid);

    final lookupRes = await ApiService.lookupUpc(widget.barcode);
    if (!mounted) return;
    if (lookupRes.error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(lookupRes.error!)));
    }
    final lookupData = lookupRes.data as Map<String, dynamic>?;
    String? productName;
    dynamic searchArg;
    if (lookupData != null) {
      productName = lookupData['title']?.toString();
      searchArg = lookupData;
    } else {
      // ask user to enter manually
      final manual = await showDialog<String?>(
          context: context,
          builder: (c) {
            final tc = TextEditingController();
            return AlertDialog(
              title: const Text('Enter product name manually'),
              content: TextField(
                  controller: tc,
                  decoration:
                      const InputDecoration(hintText: 'e.g. Dairy Milk 50g')),
              actions: [
                TextButton(
                    onPressed: () => Navigator.of(c).pop(null),
                    child: const Text('Cancel')),
                ElevatedButton(
                    onPressed: () => Navigator.of(c).pop(tc.text.trim()),
                    child: const Text('Search')),
              ],
            );
          });
      if (manual == null || manual.isEmpty) {
        if (mounted) Navigator.of(context).pop();
        return;
      }
      productName = manual;
      searchArg = manual;
    }

    final res = await searchOnlinePrices(searchArg);
    if (!mounted) return;
    if (res.error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(res.error!)));
      Navigator.of(context).pushReplacement(MaterialPageRoute(
          builder: (_) => StorePriceInput(
              productName: productName!, onlinePrice: null, sourceName: null)));
      return;
    }

    if (res.data == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No online listings found')));
      Navigator.of(context).pushReplacement(MaterialPageRoute(
          builder: (_) => StorePriceInput(
              productName: productName!, onlinePrice: null, sourceName: null)));
      return;
    }

    final onlinePrice = res.data!['lowest_price'] as double?;
    final source = res.data!['source']?.toString() ?? 'Unknown';
    final sourceLink = res.data!['source_link']?.toString();
    Navigator.of(context).pushReplacement(MaterialPageRoute(
      builder: (_) => StorePriceInput(
        productName: productName!,
        onlinePrice: onlinePrice,
        sourceName: source,
        sourceLink: sourceLink)));
  }

  @override
  Widget build(BuildContext context) {
    const gold = Color(0xFFFFD700);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 24),
            SizedBox(
              width: 72,
              height: 72,
              child: CircularProgressIndicator(color: gold, strokeWidth: 6),
            ),
            const SizedBox(height: 18),
            Text(_messages[_idx], style: const TextStyle(color: Colors.white70)),
            Expanded(
              child: Center(
                child: BannerAdWidget(
                  adUnitId: ADMOB_BANNER_UNIT_LOADING,
                  adSize: AdSize.mediumRectangle,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
