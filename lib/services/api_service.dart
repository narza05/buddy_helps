import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:developer';
import 'package:http/http.dart' as http;
import '../config.dart';

class ApiResponse<T> {
  final T? data;
  final String? error;
  const ApiResponse({this.data, this.error});
  bool get ok => error == null;
  factory ApiResponse.success(T? data) => ApiResponse(data: data);
  factory ApiResponse.failure(String msg) => ApiResponse(error: msg);
}

class ApiService {
  static Future<ApiResponse<Map<String, dynamic>?>> lookupUpc(
      String upc) async {
    try {
      log('lookupUpc: looking up UPC $upc', name: 'ApiService');
      // 1) Try BarcodeLookup if configured (broader international coverage)
      if (BARCODE_LOOKUP_KEY.isNotEmpty) {
        final uri = Uri.parse(BARCODE_LOOKUP_API).replace(queryParameters: {
          'barcode': upc,
          'key': BARCODE_LOOKUP_KEY,
          'formatted': 'y',
          'country': 'IN'
        });
        developer.log('lookupUpc (BarcodeLookup) request: $uri',
            name: 'ApiService');
        final res = await http.get(uri).timeout(const Duration(seconds: 10));
        if (res.statusCode == 200) {
          developer.log(
              'lookupUpc (BarcodeLookup) response: ${json.decode(res.body)}',
              name: 'ApiService');
          final Map<String, dynamic> data = json.decode(res.body);
          if (data['products'] != null &&
              data['products'] is List &&
              data['products'].isNotEmpty) {
            final List products = data['products'];
            dynamic best;
            for (final p in products) {
              if (_jsonContainsUpc(p, upc)) {
                best = p;
                break;
              }
            }
            best ??= products.firstWhere(
                (p) => (p['product_name'] ?? p['title'] ?? p['name']) != null,
                orElse: () => products.first);
            final title = best['product_name'] ??
                best['title'] ??
                best['name'] ??
                best['description'];
            developer.log(
                'lookupUpc (BarcodeLookup) selected: $title (matchedUpc=${_jsonContainsUpc(best, upc)})',
                name: 'ApiService');
            if (best != null) {
              final Map<String, dynamic> product = {
                'title': title?.toString(),
                'barcode': best['barcode_number'] ?? upc,
                'barcode_formats': best['barcode_formats'],
                'asin': best['asin'],
                'mpn': best['mpn'],
                'model': best['model'],
                'brand': best['brand'] ?? best['manufacturer'],
                'manufacturer': best['manufacturer'],
                'category': best['category'],
                'size': best['size'] ?? best['format'] ?? best['multipack'],
                'weight': best['weight'],
                'length': best['length'],
                'width': best['width'],
                'height': best['height'],
                'color': best['color'],
                'description': best['description'],
                'images': best['images'],
                'stores': best['stores'],
                'raw': best,
              };
              return ApiResponse.success(product);
            }
          }
        } else {
          developer.log('lookupUpc (BarcodeLookup) non-200: ${res.statusCode}',
              name: 'ApiService');
        }
      }

      // 2) Fallback: existing UPCItemDB call (keeps current behavior if no key)
      final uri2 = Uri.parse(UPC_API).replace(queryParameters: {'upc': upc});
      developer.log('lookupUpc (UPCItemDB) request: $uri2', name: 'ApiService');
      final res2 = await http.get(uri2).timeout(const Duration(seconds: 10));
      developer.log('lookupUpc (UPCItemDB) response: ${res2.statusCode}',
          name: 'ApiService');
      if (res2.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(res2.body);
        if (data['items'] != null &&
            data['items'] is List &&
            data['items'].isNotEmpty) {
          final items = data['items'] as List;
          dynamic best;
          for (final it in items) {
            if (_jsonContainsUpc(it, upc)) {
              best = it;
              break;
            }
          }
          best ??= items.first;
          final title =
              best['title'] ?? best['description'] ?? best['name']?.toString();
          developer.log(
              'lookupUpc (UPCItemDB) selected: $title (matchedUpc=${_jsonContainsUpc(best, upc)})',
              name: 'ApiService');
          final Map<String, dynamic> product = {
            'title': title?.toString(),
            'barcode': upc,
            'brand': best['brand'] ?? best['manufacturer'],
            'description': best['description'],
            'images': best['images'] ?? best['image'],
            'raw': best,
          };
          return ApiResponse.success(product);
        }
      } else {
        developer.log('lookupUpc (UPCItemDB) non-200: ${res2.statusCode}',
            name: 'ApiService');
      }

      // 3) Final fallback: use SerpApi (Google Shopping search) with the UPC as query
      if (SERPAPI_KEY.isNotEmpty) {
        final params = {
          'engine': 'google_shopping',
          'q': upc,
          'api_key': SERPAPI_KEY,
          'gl': 'in',
          'hl': 'en',
          'num': '5'
        };
        final uri3 = Uri.parse(SERP_API).replace(queryParameters: params);
        developer.log('lookupUpc (SerpApi) request: $uri3', name: 'ApiService');
        final res3 = await http.get(uri3).timeout(const Duration(seconds: 12));
        developer.log('lookupUpc (SerpApi) response: ${res3.statusCode}',
            name: 'ApiService');
        if (res3.statusCode == 200) {
          final Map<String, dynamic> data = json.decode(res3.body);
          List<dynamic>? results;
          if (data['shopping_results'] != null &&
              data['shopping_results'] is List) {
            results = data['shopping_results'];
          } else if (data['results'] != null && data['results'] is List) {
            results = data['results'];
          }
          if (results != null && results.isNotEmpty) {
            dynamic best;
            for (final r in results) {
              if (_jsonContainsUpc(r, upc)) {
                best = r;
                break;
              }
            }
            best ??= results.first;
            final title = best['title'] ??
                best['product_title'] ??
                best['snippet'] ??
                best['link'];
            developer.log(
                'lookupUpc (SerpApi) selected: $title (matchedUpc=${_jsonContainsUpc(best, upc)})',
                name: 'ApiService');
            final Map<String, dynamic> product = {
              'title': title?.toString(),
              'link': best['link'] ?? best['product_link'] ?? best['url'],
              'asin': best['asin'] ?? best['id'],
              'brand': best['brand'] ?? best['merchant'] ?? best['source'],
              'price': best['price'] ?? best['extracted_price'],
              'raw': best,
            };
            return ApiResponse.success(product);
          }
        } else {
          developer.log('lookupUpc (SerpApi) non-200: ${res3.statusCode}',
              name: 'ApiService');
        }
      }

      developer.log('lookupUpc: no items found', name: 'ApiService');
      return ApiResponse.success(null);
    } catch (e, st) {
      developer.log('lookupUpc error: $e',
          name: 'ApiService', error: e, stackTrace: st);
      return ApiResponse.failure('Failed to lookup UPC: ${e.toString()}');
    }
  }
}

class _Quantity {
  final double value; // normalized to grams or milliliters
  final String unit; // 'g' or 'ml'
  final String kind; // 'mass' or 'volume'
  const _Quantity(this.value, this.unit, this.kind);
  @override
  String toString() => '$value$unit ($kind)';
}

_Quantity? _normalizeAmount(double amount, String unitRaw) {
  final u = unitRaw.toLowerCase().replaceAll(RegExp(r'\s+'), '');
  if (u.startsWith('kg') || u.contains('kilogram'))
    return _Quantity(amount * 1000.0, 'g', 'mass');
  if (u == 'g' || u == 'gm' || u.contains('gram'))
    return _Quantity(amount, 'g', 'mass');
  if (u == 'mg') return _Quantity(amount / 1000.0, 'g', 'mass');
  // fl oz must be checked before oz so "floz" doesn't partially match
  if (u == 'floz' || u.contains('fluidounce'))
    return _Quantity(amount * 29.5735, 'ml', 'volume');
  if (u == 'oz' || u.contains('ounce'))
    return _Quantity(amount * 28.3495, 'g', 'mass');
  if (u == 'lb' || u == 'lbs' || u.contains('pound'))
    return _Quantity(amount * 453.592, 'g', 'mass');
  if (u.startsWith('l') || u.contains('litre') || u.contains('liter') || u == 'ltr')
    return _Quantity(amount * 1000.0, 'ml', 'volume');
  if (u == 'ml' || u.contains('millilitre') || u.contains('milliliter'))
    return _Quantity(amount, 'ml', 'volume');
  return null;
}

_Quantity? _extractQuantityFromString(String? text) {
  if (text == null) return null;
  final s = text.toLowerCase();

  // pattern: 2x250g or 2 x 250 g
  final rxMulti = RegExp(
      r'(\d+)\s*[x×]\s*(\d+(?:[.,]\d+)?)\s*(kg|kilogram|g|gm|gram|grams|mg|fl\s*oz|fluid\s*ounce|oz|ounce|lb|lbs|pound|l|litre|liter|ml|millilitre|milliliter|ltr)\b');
  final mMulti = rxMulti.firstMatch(s);
  if (mMulti != null) {
    final count = int.tryParse(mMulti.group(1)!) ?? 1;
    final amtStr = mMulti.group(2)!.replaceAll(',', '.');
    final amt = double.tryParse(amtStr);
    final unitRaw = mMulti.group(3)!;
    if (amt != null) return _normalizeAmount(amt * count, unitRaw);
  }

  // generic pattern: 250g, 1 kg, 500 ml, 35 oz, 2.2 lb, etc.
  final rx = RegExp(
      r'(\d+(?:[.,]\d+)?)\s*(kg|kilogram|g|gm|gram|grams|mg|fl\s*oz|fluid\s*ounce|oz|ounce|lb|lbs|pound|l|litre|liter|ml|millilitre|milliliter|ltr)\b');
  final m = rx.firstMatch(s);
  if (m != null) {
    final numStr = m.group(1)!.replaceAll(',', '.');
    final val = double.tryParse(numStr);
    final unitRaw = m.group(2)!;
    if (val != null) return _normalizeAmount(val, unitRaw);
  }

  return null;
}

double? _parsePrice(dynamic raw) {
  if (raw == null) return null;
  if (raw is num) return raw.toDouble();
  final s = raw.toString();
  final match = RegExp(r'[\d.,]+').firstMatch(s);
  if (match == null) return null;
  final digits = match.group(0)!.replaceAll(',', '');
  try {
    return double.parse(digits);
  } catch (_) {
    return null;
  }
}

// Used only for actual UPC/barcode digit matching in lookupUpc.
bool _jsonContainsUpc(dynamic node, String upc) {
  if (node == null) return false;
  final upcDigits = upc.replaceAll(RegExp(r'\D'), '');
  if (node is String) {
    final nodeDigits = node.replaceAll(RegExp(r'\D'), '');
    if (nodeDigits.isNotEmpty && nodeDigits == upcDigits) return true;
    if (node.contains(upc)) return true;
    return false;
  }
  if (node is num) return node.toString() == upc;
  if (node is Map) {
    for (final v in node.values) if (_jsonContainsUpc(v, upc)) return true;
    return false;
  }
  if (node is Iterable) {
    for (final v in node) if (_jsonContainsUpc(v, upc)) return true;
    return false;
  }
  return false;
}

// Literal substring search across a result node — used for ASIN/MPN/model matching
// where digit-only normalisation would produce false positives.
bool _resultContainsLiteral(dynamic node, String id) {
  if (node == null) return false;
  if (node is String) return node.contains(id);
  if (node is Map) {
    for (final v in node.values)
      if (_resultContainsLiteral(v, id)) return true;
    return false;
  }
  if (node is Iterable) {
    for (final v in node) if (_resultContainsLiteral(v, id)) return true;
    return false;
  }
  return false;
}

Future<ApiResponse<Map<String, dynamic>?>> searchOnlinePrices(
    dynamic queryOrProduct) async {
  try {
    String query;
    Map<String, dynamic>? product;
    if (queryOrProduct is Map<String, dynamic>) {
      product = queryOrProduct;
      final parts = <String>[];
      void addIf(dynamic v) {
        if (v == null) return;
        if (v is String && v.trim().isEmpty) return;
        parts.add(v.toString());
      }

      addIf(product['barcode']);
      addIf(product['asin']);
      addIf(product['mpn']);
      addIf(product['model']);
      addIf(product['brand']);
      addIf(product['title']);
      addIf(product['size']);
      addIf(product['weight']);
      addIf(product['color']);
      if (product['stores'] is Iterable) {
        for (final s in product['stores']) {
          if (s is Map && s['item_group_id'] != null) addIf(s['item_group_id']);
        }
      }
      query = parts.join(' ').trim();
      if (query.isEmpty) query = product['title']?.toString() ?? '';
    } else {
      query = (queryOrProduct ?? '').toString();
    }

    log(query, name: 'ApiService - searchOnlinePrices: built query');

    // Extract quantity from dedicated product fields first to avoid false matches
    // from identifiers like MPNs that incidentally contain size fragments (e.g. "CH1KG").
    _Quantity? queryQty;
    if (product != null) {
      queryQty = _extractQuantityFromString(product['size']?.toString());
      queryQty ??= _extractQuantityFromString(product['weight']?.toString());
    }
    // Fallback for raw string queries (no product map).
    queryQty ??= _extractQuantityFromString(query);
    developer.log(
        'queryQty: $queryQty (built from ${product != null ? 'product map' : 'raw query'})',
        name: 'ApiService');

    final params = {
      'engine': 'google_shopping',
      'q': query,
      'api_key': SERPAPI_KEY,
      'gl': 'in',
      'hl': 'en',
      'num': '10'
    };
    final uri = Uri.parse(SERP_API).replace(queryParameters: params);
    developer.log('searchOnlinePrices request: $uri', name: 'ApiService');
    final res = await http.get(uri).timeout(const Duration(seconds: 12));
    developer.log('searchOnlinePrices response: ${res.statusCode}',
        name: 'ApiService');
    if (res.statusCode != 200)
      return ApiResponse.failure('Search service returned ${res.statusCode}');
    final Map<String, dynamic> data = json.decode(res.body);

    List<dynamic>? results;
    if (data['shopping_results'] != null && data['shopping_results'] is List) {
      results = data['shopping_results'];
    } else if (data['results'] != null && data['results'] is List) {
      results = data['results'];
    }

    if (results == null || results.isEmpty) {
      developer.log('searchOnlinePrices: no results', name: 'ApiService');
      return ApiResponse.success(null);
    }

    final List<Map<String, dynamic>> candidates = [];

    for (final r in results) {
      final priceRaw =
          r['price'] ?? r['extracted_price'] ?? r['price_raw'] ?? r['formatted_price'];
      final p = _parsePrice(priceRaw);
      if (p == null) {
        developer.log(
            'searchOnlinePrices: skip - no price (pos=${r['position'] ?? 'n/a'} title=${r['title'] ?? ''})',
            name: 'ApiService');
        continue;
      }

      final title =
          (r['title'] ?? r['product_title'] ?? r['snippet'] ?? r['link'])
              ?.toString();
      final resultQty = _extractQuantityFromString(title);

      bool sizeMatch = false;
      if (queryQty != null && resultQty != null && queryQty.kind == resultQty.kind) {
        final rel = (resultQty.value - queryQty.value).abs() /
            (queryQty.value == 0 ? 1 : queryQty.value);
        if (rel <= 0.15) sizeMatch = true;
        developer.log(
            'searchOnlinePrices: size check pos=${r['position'] ?? 'n/a'} title=${title ?? ''} query=${queryQty.value}${queryQty.unit} result=${resultQty.value}${resultQty.unit} rel=${(rel * 100).toStringAsFixed(1)}% sizeMatch=$sizeMatch',
            name: 'ApiService');
      }

      // ID match: ASIN in link URL is the strongest signal (Amazon embeds it in /dp/ASIN).
      // Fall back to literal substring checks for barcode, MPN, and model.
      // Guards against short identifiers that would produce spurious matches.
      bool idMatch = false;
      if (product != null) {
        final link = r['link']?.toString() ?? '';
        final asin = product['asin']?.toString() ?? '';
        final barcode = product['barcode']?.toString() ?? '';
        final mpn = product['mpn']?.toString() ?? '';
        final model = product['model']?.toString() ?? '';

        if (asin.length >= 5 && link.contains(asin)) idMatch = true;
        if (!idMatch && barcode.length >= 8 && _resultContainsLiteral(r, barcode))
          idMatch = true;
        // Require minimum length to avoid single-digit or generic fragments matching.
        if (!idMatch && mpn.length >= 5 && _resultContainsLiteral(r, mpn))
          idMatch = true;
        if (!idMatch && model.length >= 5 && _resultContainsLiteral(r, model))
          idMatch = true;
      }

      final source = r['source'] ?? r['merchant'] ?? r['store'] ?? r['link']?.toString();
      final linkRaw = r['link'] ?? r['product_link'] ?? r['url'] ?? r['product_url'];

      developer.log(
          'searchOnlinePrices: result pos=${r['position'] ?? 'n/a'} price=$p idMatch=$idMatch sizeMatch=$sizeMatch title=${title ?? ''}',
          name: 'ApiService');

      candidates.add({
        'price': p,
        'idMatch': idMatch,
        'sizeMatch': sizeMatch,
        'source': source?.toString(),
        'link': linkRaw?.toString(),
        'resultQty': resultQty,
        'title': title,
      });
    }

    developer.log('searchOnlinePrices: candidates built=${candidates.length}',
        name: 'ApiService');

    if (candidates.isEmpty) {
      developer.log('searchOnlinePrices: parsed no price', name: 'ApiService');
      return ApiResponse.success(null);
    }

    // Selection priority:
    //   1. ID-confirmed results (ASIN / barcode / MPN / model found in result) — most precise
    //   2. Size-matched results — correct quantity, identity unconfirmed
    //   3. Any result — last resort when no size info is available
    // Within each tier pick the lowest price.
    Map<String, dynamic> best;
    final idMatched = candidates.where((c) => c['idMatch'] == true).toList();
    if (idMatched.isNotEmpty) {
      best = idMatched.reduce((a, b) => a['price'] < b['price'] ? a : b);
    } else {
      final sizeMatched = candidates.where((c) => c['sizeMatch'] == true).toList();
      if (sizeMatched.isNotEmpty) {
        best = sizeMatched.reduce((a, b) => a['price'] < b['price'] ? a : b);
      } else {
        best = candidates.reduce((a, b) => a['price'] < b['price'] ? a : b);
      }
    }

    final bestQty = best['resultQty'] as _Quantity?;
    developer.log(
        'searchOnlinePrices: selected ${best['price']} from ${best['source']} (idMatch=${best['idMatch']} sizeMatch=${best['sizeMatch']})',
        name: 'ApiService');

    return ApiResponse.success({
      'query': query,
      'lowest_price': best['price'] as double?,
      'source': best['source']?.toString() ?? 'Unknown',
      'source_link': best['link']?.toString(),
      'matched': best['idMatch'] == true || best['sizeMatch'] == true,
      'matched_size': bestQty?.toString(),
      'query_size': queryQty?.toString(),
    });
  } catch (e, st) {
    developer.log('searchOnlinePrices error: $e',
        name: 'ApiService', error: e, stackTrace: st);
    return ApiResponse.failure(
        'Failed to search online prices: ${e.toString()}');
  }
}
