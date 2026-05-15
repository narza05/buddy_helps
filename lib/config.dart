import 'package:flutter/foundation.dart' show kIsWeb;

const String SERPAPI_KEY =
    'e20b1def9397aa75c2d5775026ac2649105963a779da122910817579c9cf14d8';
const String BARCODE_LOOKUP_KEY = '4nuqgtl2acbyq3xwusvn7whbarpfov';

// Web builds route API calls through the Firebase Cloud Function proxy so the
// browser never makes cross-origin requests to third-party APIs directly.
const String _WEB_PROXY =
    'https://us-central1-test-fb69b.cloudfunctions.net/apiProxy';

String get SERP_API =>
    kIsWeb ? '$_WEB_PROXY/serp' : 'https://serpapi.com/search.json';

String get BARCODE_LOOKUP_API => kIsWeb
    ? '$_WEB_PROXY/barcode'
    : 'https://api.barcodelookup.com/v3/products';

String get UPC_API =>
    kIsWeb ? '$_WEB_PROXY/upc' : 'https://api.upcitemdb.com/prod/trial/lookup';

// AdMob configuration
const String ADMOB_APP_ID_ANDROID = 'ca-app-pub-5851869018270891~1825454260';
const String ADMOB_APP_ID_IOS = '';

const String ADMOB_BANNER_UNIT_HOME = 'ca-app-pub-5851869018270891/1007196617';
const String ADMOB_BANNER_UNIT_LOADING =
    'ca-app-pub-5851869018270891/4642739580';
const String ADMOB_BANNER_UNIT_STORE = 'ca-app-pub-5851869018270891/2016576242';
const String ADMOB_BANNER_UNIT_RESULTS =
    'ca-app-pub-5851869018270891/9703494579';

const List<String> ADMOB_TEST_DEVICE_IDS = [
  'C8782614A549B55A882A879CD7F44130',
];

const bool ADMOB_ENABLED = bool.fromEnvironment(
  'dart.vm.product',
);
const String ADMOB_REWARDED_UNIT = 'ca-app-pub-XXXXXXXXXXXXXXXX/XXXXXXXXXX';
