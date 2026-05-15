import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:share_plus/share_plus.dart';
import '../widgets/ad_banner.dart';
import '../config.dart';

class RevealScreen extends StatefulWidget {
  final String productName;
  final double storePrice;
  final double onlinePrice;
  final String sourceName;
  final String? sourceLink;

  const RevealScreen({super.key, required this.productName, required this.storePrice, required this.onlinePrice, required this.sourceName, this.sourceLink});

  @override
  State<RevealScreen> createState() => _RevealScreenState();
}

class _RevealScreenState extends State<RevealScreen> with TickerProviderStateMixin {
  final GlobalKey _rootKey = GlobalKey();
  bool showAnalyzing = true;
  bool showStore = false;
  bool showOnline = false;
  bool showVs = false;
  bool showSavings = false;
  bool showMeme = false;
  bool showButtons = false;
  Color background = const Color(0xFF111111);
  late final AudioPlayer _player;

  @override
  void initState() {
    super.initState();
    _player = AudioPlayer();
    WidgetsBinding.instance.addPostFrameCallback((_) => _runSequence());
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  double get savings => widget.storePrice - widget.onlinePrice;
  double get savingsPct => widget.storePrice == 0 ? 0 : (savings / widget.storePrice) * 100;

  Future<void> _runSequence() async {
    // Flash and initial effects depending on category
    if (savingsPct >= 30) {
      // heavy overpriced
      setState(() => background = Colors.red.withOpacity(0.9));
      HapticFeedback.vibrate();
      await Future.delayed(const Duration(milliseconds: 120));
      HapticFeedback.vibrate();
      await Future.delayed(const Duration(milliseconds: 120));
      HapticFeedback.vibrate();
      // play sound
      try {
        await _player.play(AssetSource('assets/sounds/cash_register.mp3'));
      } catch (_) {}
      await Future.delayed(const Duration(milliseconds: 300));
      setState(() => background = const Color(0xFF111111));
    } else if (savingsPct >= 10) {
      setState(() => background = Colors.deepOrange.withOpacity(0.5));
      await Future.delayed(const Duration(milliseconds: 300));
      setState(() => background = const Color(0xFF111111));
    } else if (savingsPct < 0) {
      // good deal - confetti
      setState(() => background = Colors.green.withOpacity(0.2));
      try {
        await _player.play(AssetSource('assets/sounds/success.mp3'));
      } catch (_) {}
      await Future.delayed(const Duration(milliseconds: 300));
      setState(() => background = const Color(0xFF111111));
    } else {
      // neutral small flash
      setState(() => background = Colors.white10);
      await Future.delayed(const Duration(milliseconds: 200));
      setState(() => background = const Color(0xFF111111));
    }

    // orchestrate reveal timings
    setState(() => showAnalyzing = false);
    await Future.delayed(const Duration(milliseconds: 300));
    setState(() => showStore = true);
    await Future.delayed(const Duration(milliseconds: 300));
    setState(() => showOnline = true);
    await Future.delayed(const Duration(milliseconds: 300));
    setState(() => showVs = true);
    await Future.delayed(const Duration(milliseconds: 400));
    setState(() => showSavings = true);
    await Future.delayed(const Duration(milliseconds: 400));
    setState(() => showMeme = true);
    await Future.delayed(const Duration(milliseconds: 400));
    setState(() => showButtons = true);
  }

  Future<void> _shareScreenshot() async {
    try {
      final boundary = _rootKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;
      final img = await boundary.toImage(pixelRatio: 3);
      final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      final bytes = byteData.buffer.asUint8List();
      final tmp = Directory.systemTemp;
      final file = await File('${tmp.path}/reveal_${DateTime.now().millisecondsSinceEpoch}.png').writeAsBytes(bytes);
      await Share.shareXFiles([XFile(file.path)], text: 'Price reveal for ${widget.productName}');
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Share failed')));
    }
  }

  Future<void> _openLink(String? url) async {
    if (url == null || url.isEmpty) return;
    final uri = Uri.tryParse(url);
    if (uri == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Invalid link')));
      return;
    }
    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open link')));
      }
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open link')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isBad = savingsPct >= 30;
    final isMed = savingsPct >= 10 && savingsPct < 30;
    final isGood = savingsPct < 0;
    final isSame = savingsPct >= 0 && savingsPct < 10;

    final storeStyle = TextStyle(fontSize: 22, color: isBad ? Colors.redAccent : Colors.white, decoration: isBad ? TextDecoration.lineThrough : TextDecoration.none);
    final onlineStyle = TextStyle(fontSize: 22, color: isBad ? const Color(0xFF00C853) : Colors.greenAccent, fontWeight: FontWeight.bold);

    String memeAsset = 'assets/memes/four.png';
    String memeCaption = "I mean... sure. Fine. Whatever.";
    if (isBad) {
      memeAsset = 'assets/memes/two.png';
      memeCaption = 'This store price just got absolutely DEMOLISHED 💀';
    } else if (isMed) {
      memeAsset = 'assets/memes/three.png';
      memeCaption = 'Bro why is it ₹${savings.toStringAsFixed(0)} more expensive here 💀';
    } else if (isGood) {
      memeAsset = 'assets/memes/four.png';
      memeCaption = 'Big brain move shopping here ngl';
    }

    return Scaffold(
      body: RepaintBoundary(
        key: _rootKey,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          color: background,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(children: [
                Align(alignment: Alignment.topLeft, child: Text(widget.productName, style: GoogleFonts.bebasNeue(fontSize: 26, color: const Color(0xFFFFD700)))),
                const SizedBox(height: 12),
                if (showAnalyzing) ...[
                  Text('ANALYZING PRICE DATA...', style: GoogleFonts.dmSans(color: Colors.white70)),
                  const SizedBox(height: 24),
                ],

                // prices row
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Expanded(
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 500),
                      opacity: showStore ? 1 : 0,
                      child: Transform.translate(offset: Offset(showStore ? 0 : -200, 0), child: _priceCard('Store', '₹${widget.storePrice.toStringAsFixed(0)}', storeStyle)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  if (showVs) Text('VS', style: GoogleFonts.bebasNeue(fontSize: 20)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 500),
                      opacity: showOnline ? 1 : 0,
                      child: Transform.translate(offset: Offset(showOnline ? 0 : 200, 0), child: _priceCard('Online', '₹${widget.onlinePrice.toStringAsFixed(0)}', onlineStyle)),
                    ),
                  ),
                ]),

                const SizedBox(height: 24),
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 400),
                  opacity: showSavings ? 1 : 0,
                  child: showSavings
                      ? Text(
                          isBad
                              ? 'ROBBERY DETECTED 🚨\nYou\'re being OVERCHARGED by ₹${savings.toStringAsFixed(0)} (${savingsPct.toStringAsFixed(0)}%)'
                              : isMed
                                  ? 'Yikes. That\'s a markup. 🤨\nYou\'re paying ₹${savings.toStringAsFixed(0)} more (${savingsPct.toStringAsFixed(0)}%)'
                                  : isGood
                                      ? 'Actually a solid deal! 🧠\nYou save ₹${(-savings).toStringAsFixed(0)}'
                                      : 'Not terrible. Could be worse.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.bebasNeue(fontSize: isBad ? 28 : 20, color: isBad ? Colors.redAccent : (isGood ? Colors.greenAccent : Colors.white)),
                        )
                      : const SizedBox.shrink(),
                ),

                const SizedBox(height: 18),
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 500),
                  opacity: showMeme ? 1 : 0,
                  child: showMeme
                      ? Column(children: [
                          SizedBox(height: 180, child: Image.asset(memeAsset, fit: BoxFit.contain)),
                          const SizedBox(height: 8),
                          Text(memeCaption, style: const TextStyle(color: Colors.white70)),
                          const SizedBox(height: 8),
                          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                            const Text('Cheapest found on ', style: TextStyle(color: Colors.white38)),
                            if (widget.sourceLink != null && widget.sourceLink!.isNotEmpty)
                              GestureDetector(
                                onTap: () => _openLink(widget.sourceLink),
                                child: Text(widget.sourceName, style: const TextStyle(color: Color(0xFF00C853), decoration: TextDecoration.underline)),
                              )
                            else
                              Text(widget.sourceName, style: const TextStyle(color: Colors.white38)),
                          ]),
                        ])
                      : const SizedBox.shrink(),
                ),

                const Spacer(),
                if (showButtons)
                  Row(children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        icon: const Text('🔍'),
                        label: const Text('SCAN ANOTHER'),
                        onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        icon: const Text('📤'),
                        label: const Text('SHARE'),
                        onPressed: _shareScreenshot,
                      ),
                    ),
                  ])
              ]),
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(child: const BannerAdWidget(adUnitId: ADMOB_BANNER_UNIT_RESULTS)),
    );
  }

  Widget _priceCard(String title, String price, TextStyle style) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: GoogleFonts.dmSans(color: Colors.white70)),
        const SizedBox(height: 8),
        Text(price, style: style),
      ]),
    );
  }
}
