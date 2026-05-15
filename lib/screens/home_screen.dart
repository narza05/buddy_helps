import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'scanner_screen.dart';
import '../widgets/ad_banner.dart';
import '../config.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const gold = Color(0xFFFFD700);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 24),
              Text('Buddy Helps',
                  style: GoogleFonts.bebasNeue(fontSize: 48, color: gold)),
              const SizedBox(height: 8),
              Text("They can't lie to you anymore.",
                  style: GoogleFonts.dmSans(fontSize: 16, color: Colors.white70)),
              const SizedBox(height: 20),
              Wrap(spacing: 10, children: [
                _badge('Real-time Pricing'),
                _badge('500K+ Products'),
                _badge('Powered by AI'),
              ]),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: gold,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shape: const StadiumBorder(),
                  ),
                  onPressed: () {
                    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ScannerScreen()));
                  },
                  child: Text('SCAN PRODUCT', style: GoogleFonts.bebasNeue(fontSize: 22)),
                ),
              ),
              const SizedBox(height: 8),
              Text('We expose retail markup since 2024', style: TextStyle(color: Colors.white38)),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(child: const BannerAdWidget(adUnitId: ADMOB_BANNER_UNIT_HOME)),
    );
  }

  Widget _badge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(6)),
      child: Text(text, style: GoogleFonts.dmSans(fontSize: 12, color: Colors.white70)),
    );
  }
}
