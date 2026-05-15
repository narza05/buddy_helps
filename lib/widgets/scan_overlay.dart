import 'package:flutter/material.dart';

class ScanOverlay extends StatelessWidget {
  const ScanOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final w = constraints.maxWidth * 0.85;
      final h = constraints.maxHeight * 0.35;
      final left = (constraints.maxWidth - w) / 2;
      final top = (constraints.maxHeight - h) / 2;

      return Stack(
        children: [
          // dim outside
          ColorFiltered(
            colorFilter: ColorFilter.mode(Colors.black.withOpacity(0.45), BlendMode.srcOut),
            child: Stack(
              children: [
                Container(
                  decoration: const BoxDecoration(color: Colors.black),
                ),
                Positioned.fromRect(
                  rect: Rect.fromLTWH(left, top, w, h),
                  child: Container(
                    color: Colors.transparent,
                  ),
                ),
              ],
            ),
          ),
          // scan zone border
          Positioned(left: left, top: top, width: w, height: h, child: _ScanZone()),
        ],
      );
    });
  }
}

class _ScanZone extends StatefulWidget {
  @override
  State<_ScanZone> createState() => _ScanZoneState();
}

class _ScanZoneState extends State<_ScanZone> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gold = const Color(0xFFFFD700);
    return Stack(children: [
      Container(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), border: Border.all(color: gold.withOpacity(0.25), width: 2)),
      ),
      // corners
      Positioned(top: 4, left: 4, child: _corner()),
      Positioned(top: 4, right: 4, child: _corner()),
      Positioned(bottom: 4, left: 4, child: _corner()),
      Positioned(bottom: 4, right: 4, child: _corner()),
      // animated laser
      AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Positioned(
            left: 0,
            right: 0,
            top: (_controller.value) * (MediaQuery.of(context).size.height * 0.35 - 4),
            child: Opacity(
              opacity: 0.9,
              child: Container(height: 2, color: Colors.redAccent.withOpacity(0.95)),
            ),
          );
        },
      ),
    ]);
  }

  Widget _corner() {
    return Container(width: 28, height: 28, decoration: BoxDecoration(border: Border.all(color: Colors.white70, width: 2), borderRadius: BorderRadius.circular(6)));
  }
}
