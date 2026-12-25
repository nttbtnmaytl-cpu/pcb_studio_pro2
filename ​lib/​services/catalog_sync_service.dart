import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/part_models.dart';

class CatalogSyncService {
  static const _cacheKey = 'pcb_parts_cache_v1';

  Future<void> loadCachedCatalog(PartCatalog catalog) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cacheKey);
    if (raw == null || raw.isEmpty) return;
    final decoded = jsonDecode(raw);
    if (decoded is List) {
      catalog.mergeRemoteParts(decoded);
    }
  }

  Future<int> syncFromUrl(String url, PartCatalog catalog) async {
    final res = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 12));
    if (res.statusCode != 200) {
      throw Exception('فشل تحديث الكتالوج: HTTP ${res.statusCode}');
    }
    final decoded = jsonDecode(res.body);
    if (decoded is! List) {
      throw Exception('صيغة كتالوج القطع غير صالحة');
    }
    catalog.mergeRemoteParts(decoded);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _cacheKey,
      jsonEncode(catalog.all.map((e) => e.toJson()).toList()),
    );
    return decoded.length;
  }
}
