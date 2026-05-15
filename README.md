# Buddy Helps

Flutter demo app that scans product barcodes and reveals online vs store prices with dramatic animations.

Features:
- Barcode scanning via `mobile_scanner`
- UPC lookup (https://api.upcitemdb.com)
- Online price scraping via SerpAPI (`google_shopping` engine)
- Animated reveal with sounds and memes

Configure `lib/config.dart` with your `SERPAPI_KEY` before running.

Run:
```
flutter pub get
flutter run
```
