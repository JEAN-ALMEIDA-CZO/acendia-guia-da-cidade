import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Cliente da API do guia (AcendiaShop: central/guia-api.php, docs/API.md "API do Guia da cidade").
/// Toda resposta boa fica guardada no aparelho: sem internet, o app mostra a última versão e avisa.
class Api {
  Api._();
  static final Api i = Api._();

  /// Endereço da API. Para testar contra o XAMPP: --dart-define=GUIA_API=http://10.0.2.2/feliz-cristais/central/guia-api
  static const base = String.fromEnvironment('GUIA_API', defaultValue: 'https://acendia.com.br/central/guia-api');
  static const tiles = String.fromEnvironment('GUIA_TILES', defaultValue: 'https://acendia.com.br/tiles/{z}/{x}/{y}.png');
  static const ua = 'AcendiaGuia/1.0 (+https://acendia.com.br)';

  final _client = http.Client();
  SharedPreferences? _prefs;
  String appMin = '1.0.0';

  Future<SharedPreferences> get prefs async => _prefs ??= await SharedPreferences.getInstance();

  Uri uri(String a, [Map<String, String> q = const {}]) {
    final p = <String, String>{'a': a};
    q.forEach((k, v) {
      if (v.isNotEmpty) p[k] = v;
    });
    return Uri.parse(base).replace(queryParameters: p);
  }

  /// GET com cache no aparelho. `fresh` false aceita a cópia guardada com menos de [maxAge].
  Future<ApiResult> get(String a, {Map<String, String> q = const {}, bool fresh = false, Duration maxAge = const Duration(minutes: 3)}) async {
    final u = uri(a, q);
    final key = 'api:${u.query}';
    final sp = await prefs;
    final saved = sp.getString(key);
    Map<String, dynamic>? cached;
    DateTime? when;
    if (saved != null) {
      try {
        final m = jsonDecode(saved) as Map<String, dynamic>;
        cached = (m['d'] as Map).cast<String, dynamic>();
        when = DateTime.fromMillisecondsSinceEpoch(m['t'] as int);
      } catch (_) {}
    }
    if (!fresh && cached != null && when != null && DateTime.now().difference(when) < maxAge) {
      return ApiResult(cached, stale: false, savedAt: when);
    }
    try {
      final r = await _client.get(u, headers: {'Accept': 'application/json', 'User-Agent': ua}).timeout(const Duration(seconds: 15));
      final body = utf8.decode(r.bodyBytes);
      final d = body.isNotEmpty ? (jsonDecode(body) as Map).cast<String, dynamic>() : <String, dynamic>{};
      if (r.statusCode == 200 && d['ok'] == true) {
        appMin = (d['app_min'] ?? appMin).toString();
        unawaited(sp.setString(key, jsonEncode({'t': DateTime.now().millisecondsSinceEpoch, 'd': d})));
        return ApiResult(d);
      }
      if (r.statusCode == 404) throw ApiError((d['msg'] ?? 'Não encontrado.').toString(), notFound: true);
      throw ApiError((d['msg'] ?? 'O guia não respondeu agora.').toString());
    } on ApiError {
      rethrow;
    } catch (_) {
      if (cached != null) return ApiResult(cached, stale: true, savedAt: when);
      throw ApiError('Sem conexão. Confira a internet e tente de novo.', offline: true);
    }
  }

  /// Conta Acendia (POST a=conta). Devolve o corpo ou lança [AccountError] com o motivo (senha, espera, acesso, codigo,
  /// vencido, dados, existe, sessao, rede) para a tela trocar o desenho do balcão.
  Future<Map<String, dynamic>> account(String op, {Map<String, dynamic> body = const {}, String? token}) async {
    http.Response r;
    try {
      r = await _client
          .post(
            uri('conta'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              'User-Agent': ua,
              if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
            },
            body: jsonEncode({'op': op, ...body}),
          )
          .timeout(const Duration(seconds: 20));
    } catch (_) {
      throw AccountError('rede', 'Sem conexão. Confira a internet e tente de novo.');
    }
    Map<String, dynamic> d = {};
    try {
      d = (jsonDecode(utf8.decode(r.bodyBytes)) as Map).cast<String, dynamic>();
    } catch (_) {}
    if (r.statusCode == 200 && d['ok'] == true) {
      appMin = (d['app_min'] ?? appMin).toString();
      return d;
    }
    throw AccountError((d['erro'] ?? (r.statusCode >= 500 ? 'outro' : 'dados')).toString(), (d['msg'] ?? 'Não deu certo agora. Tente de novo em instantes.').toString());
  }

  /// Conta um toque num botão da loja para o relatório do guia (sem nada sobre quem tocou).
  void click(String store, String kind) {
    unawaited(
      _client
          .post(uri('clique'), headers: {'Content-Type': 'application/json', 'User-Agent': ua}, body: jsonEncode({'loja': store, 'tipo': kind}))
          .timeout(const Duration(seconds: 8))
          .then((_) {}, onError: (_) {}),
    );
  }
}

class ApiResult {
  ApiResult(this.data, {this.stale = false, this.savedAt});
  final Map<String, dynamic> data;
  final bool stale;
  final DateTime? savedAt;
  List<Map<String, dynamic>> list(String k) => ((data[k] as List?) ?? const []).map((e) => (e as Map).cast<String, dynamic>()).toList();
}

class AccountError implements Exception {
  AccountError(this.kind, this.message);
  final String kind;
  final String message;
  @override
  String toString() => message;
}

class ApiError implements Exception {
  ApiError(this.message, {this.offline = false, this.notFound = false});
  final String message;
  final bool offline;
  final bool notFound;
  @override
  String toString() => message;
}

/// Versão a.b.c menor que outra?
bool versionLess(String a, String b) {
  List<int> p(String v) => v.split('+').first.split('.').map((x) => int.tryParse(x) ?? 0).toList()..addAll([0, 0, 0]);
  final x = p(a), y = p(b);
  for (var k = 0; k < 3; k++) {
    if (x[k] != y[k]) return x[k] < y[k];
  }
  return false;
}
