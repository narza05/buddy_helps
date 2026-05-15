import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'reveal_screen.dart';
import '../widgets/ad_banner.dart';
import '../config.dart';

class StorePriceInput extends StatefulWidget {
  final String productName;
  final double? onlinePrice;
  final String? sourceName;
  final String? sourceLink;

  const StorePriceInput(
      {super.key,
      required this.productName,
      this.onlinePrice,
      this.sourceName,
      this.sourceLink});

  @override
  State<StorePriceInput> createState() => _StorePriceInputState();
}

class _StorePriceInputState extends State<StorePriceInput> {
  String _value = '';

  void _append(String s) {
    setState(() {
      if (s == '.' && _value.contains('.')) return;
      _value = '$_value$s';
    });
  }

  void _backspace() {
    if (_value.isEmpty) return;
    setState(() => _value = _value.substring(0, _value.length - 1));
  }

  double? get _parsed => _value.isEmpty ? null : double.tryParse(_value);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Store price', style: GoogleFonts.dmSans())),
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(widget.productName,
                  style: GoogleFonts.bebasNeue(
                      fontSize: 22, color: const Color(0xFFFFD700))),
              const SizedBox(height: 8),
              Text(
                  widget.onlinePrice != null
                      ? 'Online from ₹${widget.onlinePrice!.toStringAsFixed(0)} (${widget.sourceName ?? 'online'})'
                      : 'No online price found',
                  style: const TextStyle(color: Colors.white70)),
            ]),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            alignment: Alignment.centerRight,
            child: Text(_value.isEmpty ? 'Enter store price' : '₹$_value',
                style: GoogleFonts.dmSans(fontSize: 36, color: Colors.white)),
          ),
          const SizedBox(height: 8),
          Expanded(child: _buildNumPad()),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(children: [
              Expanded(
                child: ElevatedButton.icon(
                  icon: const Text('🔍'),
                  label: const Text('SCAN ANOTHER'),
                  onPressed: () =>
                      Navigator.of(context).popUntil((route) => route.isFirst),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00C853)),
                  onPressed: _parsed == null || widget.onlinePrice == null
                      ? null
                      : () {
                          Navigator.of(context)
                              .pushReplacement(MaterialPageRoute(
                                  builder: (_) => RevealScreen(
                                        productName: widget.productName,
                                        storePrice: _parsed!,
                                        onlinePrice: widget.onlinePrice!,
                                        sourceName:
                                            widget.sourceName ?? 'Online',
                                        sourceLink: widget.sourceLink,
                                      )));
                        },
                  child: Text('REVEAL TRUTH', style: GoogleFonts.bebasNeue()),
                ),
              )
            ]),
          )
        ]),
      ),
      bottomNavigationBar: SafeArea(
          child: const BannerAdWidget(adUnitId: ADMOB_BANNER_UNIT_STORE)),
    );
  }

  Widget _buildNumPad() {
    final keys = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['.', '0', '<']
    ];
    return Column(
        children: keys.map((row) {
      return Expanded(
        child: Row(
            children: row.map((k) {
          return Expanded(
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6),
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white10,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12))),
                onPressed: () {
                  if (k == '<') {
                    _backspace();
                  } else {
                    _append(k);
                  }
                },
                child: Text(k, style: GoogleFonts.dmSans(fontSize: 24)),
              ),
            ),
          );
        }).toList()),
      );
    }).toList());
  }
}
