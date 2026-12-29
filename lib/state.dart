import 'dart:convert';
import 'dart:math';

import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';

import 'account.dart';
import 'api.dart';

/// O que o app guarda no aparelho: cidade escolhida, lojas favoritas (com o cartão, para abrir sem internet),
/// buscas recentes e se a pessoa já passou pela abertura. Nada disso sai do aparelho.
class AppState extends ChangeNotifier {
  AppState._();
  static final AppState i = AppState._();

  String city = '';
  String cityName = '';
  bool onboarded = false;
  final Map<String, Map<String, dynamic>> favs = {};
  final List<String> recent = [];
  List<Map<String, dynamic>> cities = [];
  Map<String, Map<String, dynamic>> segments = {};
  ({double lat, double lng})? here;

  Future<void> load() async {
    final sp = await Api.i.prefs;
    city = sp.getString('city') ?? '';
    cityName = sp.getString('city_name') ?? '';
    onboarded = sp.getBool('onboarded') ?? false;
    try {
      final f = jsonDecode(sp.getString('favs') ?? '{}') as Map;
      f.forEach((k, v) => favs[k.toString()] = (v as Map).cast<String, dynamic>());
    } catch (_) {}
    recent.addAll(sp.getStringList('recent') ?? const []);
  }

  Future<void> setCity(String slug, String name) async {
    city = slug;
    cityName = name;
    onboarded = true;
    final sp = await Api.i.prefs;
    await sp.setString('city', slug);
    await sp.setString('city_name', name);
    await sp.setBool('onboarded', true);
    notifyListeners();
  }

  bool isFav(String slug) => favs.containsKey(slug);

  Future<void> toggleFav(Map<String, dynamic> store) async {
    final slug = store['slug'] as String;
    final on = favs.remove(slug) == null;
    if (on) {
      favs[slug] = Map.of(store)..removeWhere((k, _) => !_cardKeys.contains(k));
    }
    Account.i.syncFav(slug, on);
    await (await Api.i.prefs).setString('favs', jsonEncode(favs));
    notifyListeners();
  }

  /// Favoritas vindas da conta: passam a ser as do aparelho (as que sumiram do guia ficam fora).
  Future<void> mergeFavs(List<Map<String, dynamic>> cards, Set<String> slugs) async {
    for (final c in cards) {
      favs[c['slug'] as String] = Map.of(c)..removeWhere((k, _) => !_cardKeys.contains(k));
    }
    favs.removeWhere((k, _) => !slugs.contains(k) && cards.every((c) => c['slug'] != k));
    await (await Api.i.prefs).setString('favs', jsonEncode(favs));
    notifyListeners();
  }

  /// Atualiza o cartão guardado de uma favorita com o que veio da API.
  Future<void> refreshFav(Map<String, dynamic> store) async {
    final slug = store['slug'] as String?;
    if (slug == null || !favs.containsKey(slug)) return;
    favs[slug] = Map.of(store)..removeWhere((k, _) => !_cardKeys.contains(k));
    await (await Api.i.prefs).setString('favs', jsonEncode(favs));
  }

  Future<void> addRecent(String q) async {
    q = q.trim();
    if (q.length < 2) return;
    recent.remove(q);
    recent.insert(0, q);
    if (recent.length > 8) recent.removeRange(8, recent.length);
    await (await Api.i.prefs).setStringList('recent', recent);
    notifyListeners();
  }

  Future<void> clearRecent() async {
    recent.clear();
    await (await Api.i.prefs).remove('recent');
    notifyListeners();
  }

  void setCatalog(ApiResult r) {
    if (r.data['cities'] is List) cities = r.list('cities');
    if (r.data['segments'] is List) {
      for (final s in r.list('segments')) {
        segments[s['key'] as String] = s;
      }
    }
  }

  /// Posição aproximada (precisão baixa basta para achar a cidade e ordenar por distância). Null se a pessoa não deixou.
  Future<({double lat, double lng})?> locate() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      var p = await Geolocator.checkPermission();
      if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
      if (p == LocationPermission.denied || p == LocationPermission.deniedForever) return null;
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.low, timeLimit: Duration(seconds: 12)),
      );
      here = (lat: pos.latitude, lng: pos.longitude);
      notifyListeners();
      return here;
    } catch (_) {
      return null;
    }
  }

  /// Cidade do guia mais perto de um ponto (até 60 km).
  Map<String, dynamic>? nearestCity(double lat, double lng) {
    Map<String, dynamic>? best;
    var d = 60.0;
    for (final c in cities) {
      if (c['lat'] == null || c['lng'] == null) continue;
      final k = km(lat, lng, (c['lat'] as num).toDouble(), (c['lng'] as num).toDouble());
      if (k < d) {
        d = k;
        best = c;
      }
    }
    return best;
  }
}

const _cardKeys = {
  'slug',
  'name',
  'segment',
  'city',
  'city_slug',
  'uf',
  'logo',
  'photos',
  'about',
  'rating',
  'reviews_n',
  'products_n',
  'offers_n',
  'lat',
  'lng',
  'pickup',
  'delivery',
  'today',
  'recommended',
  'verified',
  'badge',
  'open',
  'color',
  'accent',
};

double km(double a, double b, double c, double d) {
  const r = pi / 180;
  final x = sin((c - a) * r / 2), y = sin((d - b) * r / 2);
  return 12742 * asin(sqrt(x * x + cos(a * r) * cos(c * r) * y * y));
}

String fmtKm(double k) => k < 1 ? '${(k * 1000).round()} m' : '${k.toStringAsFixed(k < 10 ? 1 : 0).replaceAll('.', ',')} km';

String money(num? v) {
  if (v == null) return '';
  final s = v.toStringAsFixed(2).split('.');
  final buf = StringBuffer();
  final n = s[0];
  for (var k = 0; k < n.length; k++) {
    if (k > 0 && (n.length - k) % 3 == 0) buf.write('.');
    buf.write(n[k]);
  }
  return 'R\$ $buf,${s[1]}';
}

String dateBr(String? iso) {
  if (iso == null || iso.length < 10) return '';
  return '${iso.substring(8, 10)}/${iso.substring(5, 7)}';
}
