import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'api.dart';
import 'state.dart';

/// Conta Acendia no app: a mesma do site (/conta). A chave fica no armazenamento do próprio app (só ele lê) e o servidor
/// guarda só o hash dela; "Sair de todos os aparelhos" e senha nova derrubam todas. Favoritas da conta e do aparelho se
/// juntam ao entrar e seguem juntas depois.
class Account extends ChangeNotifier {
  Account._();
  static final Account i = Account._();

  String? _token;
  Map<String, dynamic>? me;
  int unread = 0;

  bool get signedIn => _token != null && me != null;
  String get first => (me?['first'] ?? '').toString();
  String get name => (me?['name'] ?? '').toString();
  String get email => (me?['email'] ?? '').toString();
  bool get verified => me?['verified'] == true;

  String get initials {
    final p = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (p.isEmpty) return '';
    return (p.first[0] + (p.length > 1 ? p.last[0] : '')).toUpperCase();
  }

  Future<void> load() async {
    final sp = await Api.i.prefs;
    _token = sp.getString('acc_token');
    final m = sp.getString('acc_me');
    if (_token != null && m != null) {
      try {
        me = (jsonDecode(m) as Map).cast<String, dynamic>();
        unread = (me?['notifs_unread'] as num?)?.toInt() ?? 0;
      } catch (_) {}
    }
    if (_token != null) unawaited(refresh());
  }

  Future<void> _save(Map<String, dynamic> d) async {
    final sp = await Api.i.prefs;
    if (d['token'] is String) {
      _token = d['token'] as String;
      await sp.setString('acc_token', _token!);
    }
    if (d['account'] is Map) {
      me = (d['account'] as Map).cast<String, dynamic>();
      unread = (me?['notifs_unread'] as num?)?.toInt() ?? 0;
      await sp.setString('acc_me', jsonEncode(me));
    }
    if (d['fav_cards'] is List) {
      await AppState.i.mergeFavs(((d['fav_cards'] as List).map((e) => (e as Map).cast<String, dynamic>())).toList(),
          ((d['favs'] as List?) ?? const []).map((e) => e.toString()).toSet());
    }
    notifyListeners();
  }

  /// Entrou ou criou: manda as favoritas do aparelho para a conta e traz as da conta.
  Future<void> _welcome(Map<String, dynamic> d) async {
    final local = AppState.i.favs.keys.toList();
    if (local.isNotEmpty && d['token'] is String) {
      try {
        d = {...d, ...await Api.i.account('favoritas', token: d['token'] as String, body: {'add': local})};
      } catch (_) {}
    }
    await _save(d);
  }

  Future<void> signIn(String email, String pass) async => _welcome(await Api.i.account('entrar', body: {'email': email.trim(), 'senha': pass}));

  /// Passo 1 do cadastro: manda o código. Devolve (ticket, pronto) — quando o servidor não envia e-mail, já vem "pronto".
  Future<({String? ticket, String? ready})> sendCode(String email) async {
    final d = await Api.i.account('codigo', body: {'email': email.trim()});
    return (ticket: d['ticket'] as String?, ready: d['ready'] as String?);
  }

  /// Passo 2: confere o código. Devolve o "pronto" ou null quando o e-mail já tem conta.
  Future<String?> checkCode(String ticket, String code) async {
    final d = await Api.i.account('confirmar', body: {'ticket': ticket, 'codigo': code});
    return d['exists'] == true ? null : d['ready'] as String?;
  }

  Future<void> create(String ready, String name, String pass, bool marketing) async =>
      _welcome(await Api.i.account('criar', body: {'ready': ready, 'nome': name.trim(), 'senha': pass, 'aceite': true, 'marketing': marketing}));

  Future<String> forgot(String email) async => ((await Api.i.account('esqueci', body: {'email': email.trim()}))['msg'] ?? '').toString();

  Future<void> refresh() async {
    if (_token == null) return;
    try {
      await _save(await Api.i.account('eu', token: _token));
    } on AccountError catch (e) {
      if (e.kind == 'sessao') await _drop();
    }
  }

  /// Favorita marcada ou desmarcada no aparelho: segue para a conta (sem travar a tela).
  void syncFav(String slug, bool on) {
    if (_token == null) return;
    unawaited(Api.i.account('favoritas', token: _token, body: on ? {'add': [slug]} : {'remove': [slug]}).then((_) {}, onError: (e) {
      if (e is AccountError && e.kind == 'sessao') _drop();
    }));
  }

  Future<void> update(String name, String phone, bool marketing) async =>
      _save(await Api.i.account('dados', token: _token, body: {'nome': name, 'telefone': phone, 'marketing': marketing}));

  Future<String> resend() async => ((await Api.i.account('reenviar', token: _token))['msg'] ?? '').toString();

  Future<List<Map<String, dynamic>>> notifs() async {
    final d = await Api.i.account('avisos', token: _token);
    return ((d['items'] as List?) ?? const []).map((e) => (e as Map).cast<String, dynamic>()).toList();
  }

  Future<void> markRead() async {
    try {
      await Api.i.account('avisos_lidos', token: _token);
      unread = 0;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> signOut({bool all = false}) async {
    try {
      await Api.i.account(all ? 'sair_todos' : 'sair', token: _token);
    } catch (_) {}
    await _drop();
  }

  Future<void> delete(String pass) async {
    await Api.i.account('excluir', token: _token, body: {'senha': pass});
    await _drop();
  }

  Future<void> _drop() async {
    _token = null;
    me = null;
    unread = 0;
    final sp = await Api.i.prefs;
    await sp.remove('acc_token');
    await sp.remove('acc_me');
    notifyListeners();
  }
}
