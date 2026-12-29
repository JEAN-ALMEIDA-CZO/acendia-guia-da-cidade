import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../account.dart';
import '../api.dart';
import '../art/cenas.g.dart';
import '../art/scene.dart';
import '../theme.dart';
import '../widgets/brand.dart';
import '../widgets/common.dart';

/// Entrar, criar conta (e-mail, código, nome e senha) e esqueci a senha, com o balcão do site: quem atende, a luminária
/// com a chama-folha soltando brasas e o objeto do ar de cada passo. Quando não dá certo, a pessoa balança a cabeça,
/// a luz enfraquece e o objeto vira o motivo (cadeado, relógio, placa de fechado, tomada solta). Deu certo: a luz sai
/// da luminária e toma a tela, e vira o carregamento.
enum AuthStep { entrar, email, codigo, dados, esqueci, enviado }

const _help = 'https://acendia.com.br/central/ajuda';
const _privacy = 'https://acendia.com.br/central/documento?d=privacidade';
const _terms = 'https://acendia.com.br/central/documento?d=termos';

/// Abre a tela de entrar por cima de tudo. Devolve true quando a pessoa entrou ou criou a conta.
Future<bool> openAuth(BuildContext context, {AuthStep start = AuthStep.entrar, String reason = ''}) async {
  final r = await Navigator.of(context, rootNavigator: true).push<bool>(PageRouteBuilder(
    transitionDuration: const Duration(milliseconds: 420),
    reverseTransitionDuration: const Duration(milliseconds: 280),
    pageBuilder: (_, a, _) => AuthScreen(start: start, reason: reason),
    transitionsBuilder: (_, a, _, child) {
      final c = CurvedAnimation(parent: a, curve: const Cubic(.22, .8, .24, 1));
      return FadeTransition(opacity: c, child: SlideTransition(position: Tween(begin: const Offset(0, .04), end: Offset.zero).animate(c), child: child));
    },
  ));
  if (r == true && context.mounted) topToast(context, 'Que bom te ver, ${Account.i.first}', initials: Account.i.initials);
  return r == true;
}

class AuthScreen extends StatefulWidget {
  final AuthStep start;
  final String reason;
  const AuthScreen({super.key, this.start = AuthStep.entrar, this.reason = ''});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  late AuthStep _step = widget.start;
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _code = TextEditingController();
  final _name = TextEditingController();
  final _passF = FocusNode();
  final _sceneKey = GlobalKey();
  bool _show = false, _busy = false, _agree = false, _mkt = false;
  String? _err, _errKind, _note;
  String _ticket = '', _ready = '';
  int _wait = 0;
  Timer? _tick;
  OverlayEntry? _flood;

  @override
  void initState() {
    super.initState();
    _passF.addListener(() => setState(() {}));
    for (final c in [_email, _pass, _code, _name]) {
      c.addListener(_calm);
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    _flood?.remove();
    for (final c in [_email, _pass, _code, _name]) {
      c.dispose();
    }
    _passF.dispose();
    super.dispose();
  }

  void _calm() {
    if (_err != null) setState(() => _err = _errKind = null);
  }

  SceneDef get _scene => switch (_step) {
        AuthStep.entrar => axEntrar,
        AuthStep.email || AuthStep.dados => axCriar,
        AuthStep.codigo || AuthStep.enviado => axCodigo,
        AuthStep.esqueci => axEsqueci,
      };

  Set<String> get _state {
    if (_errKind != null) {
      const map = {'senha': 'senha', 'espera': 'espera', 'acesso': 'acesso', 'rede': 'rede', 'codigo': 'codigo', 'vencido': 'codigo'};
      return {'oops', 'er:${map[_errKind] ?? 'outro'}'};
    }
    return {if (_passF.hasFocus && !_show) 'secret'};
  }

  void _go(AuthStep s) {
    HapticFeedback.selectionClick();
    setState(() {
      _step = s;
      _err = _errKind = _note = null;
    });
  }

  void _fail(Object e) {
    HapticFeedback.mediumImpact();
    setState(() {
      if (e is AccountError) {
        _err = e.message;
        _errKind = e.kind;
      } else {
        _err = 'Não deu certo agora. Tente de novo em instantes.';
        _errKind = 'outro';
      }
    });
  }

  Future<void> _run(Future<void> Function() f) async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _err = _errKind = null;
    });
    try {
      await f();
    } catch (e) {
      _fail(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  bool _emailOk(String v) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim());

  void _need(String msg) {
    HapticFeedback.mediumImpact();
    setState(() {
      _err = msg;
      _errKind = 'dados';
    });
  }

  Future<void> _signIn() async {
    if (!_emailOk(_email.text) || _pass.text.isEmpty) return _need('Digite o e-mail e a senha.');
    await _run(() async {
      await Account.i.signIn(_email.text, _pass.text);
      _done();
    });
  }

  Future<void> _sendCode() async {
    if (!_emailOk(_email.text)) return _need('Digite um e-mail válido.');
    await _run(() async {
      final r = await Account.i.sendCode(_email.text);
      if (r.ready != null) {
        _ready = r.ready!;
        _go(AuthStep.dados);
      } else {
        _ticket = r.ticket ?? '';
        _code.clear();
        _cool();
        _go(AuthStep.codigo);
      }
    });
  }

  void _cool() {
    _wait = 30;
    _tick?.cancel();
    _tick = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _wait = (_wait - 1).clamp(0, 30));
      if (_wait == 0) t.cancel();
    });
  }

  Future<void> _checkCode() async {
    final c = _code.text.replaceAll(RegExp(r'\D'), '');
    if (c.length != 6) return _need('O código tem 6 números.');
    await _run(() async {
      final ready = await Account.i.checkCode(_ticket, c);
      if (ready == null) {
        _go(AuthStep.entrar);
        setState(() => _note = 'Você já tem conta com este e-mail. Entre com a sua senha ou toque em "Esqueci a senha".');
      } else {
        _ready = ready;
        _go(AuthStep.dados);
      }
    });
  }

  Future<void> _create() async {
    if (_name.text.trim().length < 2) return _need('Diga como podemos te chamar.');
    if (_pass.text.length < 8) return _need('A senha precisa de 8 caracteres ou mais.');
    if (!_agree) return _need('Para criar a conta, aceite os termos e a política de privacidade.');
    await _run(() async {
      await Account.i.create(_ready, _name.text, _pass.text, _mkt);
      _done();
    });
  }

  Future<void> _forgot() async {
    if (!_emailOk(_email.text)) return _need('Digite o e-mail da conta.');
    await _run(() async {
      final m = await Account.i.forgot(_email.text);
      _go(AuthStep.enviado);
      setState(() => _note = m);
    });
  }

  /// A luz sai da chama da luminária e cobre a tela; depois fecha a tela de entrar.
  void _done() {
    HapticFeedback.lightImpact();
    final box = _sceneKey.currentContext?.findRenderObject() as RenderBox?;
    var at = Offset(MediaQuery.sizeOf(context).width / 2, 160);
    if (box != null && box.hasSize) {
      final k = box.size.width / _scene.w;
      at = box.localToGlobal(Offset(113 * k, 196 * k));
    }
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      Navigator.of(context).pop(true);
      return;
    }
    _flood = OverlayEntry(
      builder: (_) => LightFlood(
        from: at,
        onDone: () {
          _flood?.remove();
          _flood = null;
          if (mounted) Navigator.of(context).pop(true);
        },
      ),
    );
    Overlay.of(context, rootOverlay: true).insert(_flood!);
  }

  // ---------- tela ----------

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final wide = size.width >= 840;
    final stage = _Stage(sceneKey: _sceneKey, scene: _scene, state: _state, wide: wide);
    final form = _form(context);
    final back = Semantics(
      button: true,
      label: 'Voltar',
      child: InkResponse(
        onTap: () {
          if (_step == AuthStep.codigo) return _go(AuthStep.email);
          if (_step == AuthStep.dados) return _go(AuthStep.email);
          if (_step == AuthStep.esqueci || _step == AuthStep.enviado || (_step == AuthStep.email && widget.start == AuthStep.entrar)) return _go(AuthStep.entrar);
          Navigator.of(context).maybePop(false);
        },
        radius: 24,
        child: const SizedBox(width: 44, height: 44, child: Icon(Icons.arrow_back_rounded, color: Ac.carvao)),
      ),
    );
    final close = Semantics(
      button: true,
      label: 'Fechar',
      child: InkResponse(
        onTap: () => Navigator.of(context).maybePop(false),
        radius: 24,
        child: const SizedBox(width: 44, height: 44, child: Icon(Icons.close_rounded, color: Ac.carvao)),
      ),
    );
    final first = _step == widget.start;
    return Theme(
      data: acTheme(Brightness.light),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(
          backgroundColor: const Color(0xFFFFFBF8),
          body: wide
              ? Row(children: [
                  Expanded(
                    child: SafeArea(
                      child: Column(children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                          child: Row(children: [first ? close : back, const Spacer(), const AcWordmark(height: 26)]),
                        ),
                        Expanded(child: Center(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(40, 12, 40, 32), child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420), child: form)))),
                      ]),
                    ),
                  ),
                  SizedBox(width: (size.width * .46).clamp(360, 640), child: Padding(padding: const EdgeInsets.fromLTRB(0, 16, 16, 16), child: stage)),
                ])
              : CustomScrollView(slivers: [
                  SliverToBoxAdapter(
                    child: Stack(children: [
                      SizedBox(height: (size.height * .4).clamp(250, 380), child: stage),
                      SafeArea(
                        bottom: false,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(8, 4, 16, 0),
                          child: Row(children: [first ? close : back, const Spacer(), const AcWordmark(height: 22)]),
                        ),
                      ),
                    ]),
                  ),
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(24, 20, 24, 24 + MediaQuery.paddingOf(context).bottom),
                    sliver: SliverToBoxAdapter(child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 460), child: form))),
                  ),
                ]),
        ),
      ),
    );
  }

  Widget _title(String t, String sub) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(t, style: const TextStyle(fontFamily: Ac.display, fontWeight: FontWeight.w600, fontSize: 31, height: 1.06, letterSpacing: -.7, color: Color(0xFF2A1A13))),
        const SizedBox(height: 8),
        Text(sub, style: const TextStyle(fontSize: 15.5, height: 1.45, color: Color(0xFF75655C))),
        const SizedBox(height: 20),
      ]);

  InputDecoration _deco(String label, {Widget? suffix, String? hint}) => InputDecoration(
        labelText: label,
        hintText: hint,
        filled: true,
        fillColor: const Color(0xFFFFFDFB),
        suffixIcon: suffix,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFCDB9AD))),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFCDB9AD))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Ac.brasa, width: 2)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      );

  Widget _emailField({VoidCallback? submit}) => TextField(
        controller: _email,
        keyboardType: TextInputType.emailAddress,
        autofillHints: const [AutofillHints.email],
        textInputAction: submit == null ? TextInputAction.next : TextInputAction.go,
        autocorrect: false,
        enableSuggestions: false,
        autofocus: false,
        onSubmitted: submit == null ? null : (_) => submit(),
        decoration: _deco('E-mail'),
      );

  Widget _passField({required String label, required VoidCallback submit, bool fresh = false}) => TextField(
        controller: _pass,
        focusNode: _passF,
        obscureText: !_show,
        autofillHints: [fresh ? AutofillHints.newPassword : AutofillHints.password],
        textInputAction: TextInputAction.go,
        onSubmitted: (_) => submit(),
        decoration: _deco(label,
            suffix: IconButton(
              tooltip: _show ? 'Esconder a senha' : 'Mostrar a senha',
              onPressed: () => setState(() => _show = !_show),
              icon: Icon(_show ? Icons.visibility_off_outlined : Icons.visibility_outlined),
            )),
      );

  Widget _button(String label, VoidCallback onTap) => SizedBox(
        width: double.infinity,
        height: 52,
        child: FilledButton(
          onPressed: _busy ? null : onTap,
          style: FilledButton.styleFrom(backgroundColor: Ac.brasa, disabledBackgroundColor: Ac.brasa.withValues(alpha: .7), foregroundColor: Colors.white),
          child: _busy
              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
              : Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        ),
      );

  Widget _link(String label, VoidCallback onTap) => TextButton(
        onPressed: _busy ? null : onTap,
        style: TextButton.styleFrom(foregroundColor: Ac.brasa, minimumSize: const Size(44, 44), padding: const EdgeInsets.symmetric(horizontal: 8)),
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      );

  Widget _msg() {
    final m = _err ?? _note;
    if (m == null) return const SizedBox.shrink();
    final bad = _err != null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Semantics(
        liveRegion: true,
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          decoration: BoxDecoration(color: bad ? const Color(0xFFFCEBE8) : const Color(0xFFFFF3EB), borderRadius: BorderRadius.circular(14)),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            AcIcon(bad ? 'info' : 'mail', size: 20, color: bad ? const Color(0xFF9B2C22) : Ac.brasa, mark: Ac.chama),
            const SizedBox(width: 10),
            Expanded(child: Text(m, style: TextStyle(color: bad ? const Color(0xFF7A231B) : const Color(0xFF5F3A28), height: 1.35))),
          ]),
        ),
      ),
    );
  }

  Widget _foot() => Padding(
        padding: const EdgeInsets.only(top: 22),
        child: Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, children: [
          _small('Central de ajuda', _help),
          const Text('·', style: TextStyle(color: Color(0xFF75655C))),
          _small('Termos', _terms),
          const Text('·', style: TextStyle(color: Color(0xFF75655C))),
          _small('Privacidade', _privacy),
        ]),
      );

  Widget _small(String t, String url) => TextButton(
        onPressed: () => openUrl(context, url),
        style: TextButton.styleFrom(foregroundColor: const Color(0xFF75655C), minimumSize: const Size(44, 40), padding: const EdgeInsets.symmetric(horizontal: 8)),
        child: Text(t, style: const TextStyle(fontSize: 13)),
      );

  Widget _form(BuildContext context) {
    final body = switch (_step) {
      AuthStep.entrar => [
          _title('Que bom te ver', widget.reason.isNotEmpty ? widget.reason : 'Entre com a sua conta Acendia, a mesma do site e das lojas da plataforma.'),
          _msg(),
          AutofillGroup(child: Column(children: [_emailField(), const SizedBox(height: 12), _passField(label: 'Senha', submit: _signIn)])),
          Align(alignment: Alignment.centerRight, child: _link('Esqueci a senha', () => _go(AuthStep.esqueci))),
          const SizedBox(height: 4),
          _button('Entrar', _signIn),
          const SizedBox(height: 14),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Text('Ainda não tem conta?', style: TextStyle(color: Color(0xFF75655C))),
            _link('Criar conta', () => _go(AuthStep.email)),
          ]),
        ],
      AuthStep.email => [
          _title('Uma conta para todas as lojas', 'Comece pelo e-mail. Mandamos um código para confirmar que é você.'),
          _msg(),
          _emailField(submit: _sendCode),
          const SizedBox(height: 16),
          _button('Mandar o código', _sendCode),
          const SizedBox(height: 14),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Text('Já tem conta?', style: TextStyle(color: Color(0xFF75655C))),
            _link('Entrar', () => _go(AuthStep.entrar)),
          ]),
        ],
      AuthStep.codigo => [
          _title('Confira o seu e-mail', 'Digite o código de 6 números que mandamos para ${_email.text.trim()}. Ele vale por 15 minutos.'),
          _msg(),
          TextField(
            controller: _code,
            keyboardType: TextInputType.number,
            autofillHints: const [AutofillHints.oneTimeCode],
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 28, letterSpacing: 12, fontWeight: FontWeight.w700, fontFeatures: [FontFeature.tabularFigures()]),
            textInputAction: TextInputAction.go,
            onChanged: (v) {
              if (v.length == 6) _checkCode();
            },
            onSubmitted: (_) => _checkCode(),
            decoration: _deco('Código', hint: '000000'),
          ),
          const SizedBox(height: 16),
          _button('Confirmar', _checkCode),
          const SizedBox(height: 10),
          Wrap(alignment: WrapAlignment.center, children: [
            _wait > 0
                ? Padding(padding: const EdgeInsets.all(12), child: Text('Outro código em $_wait s', style: const TextStyle(color: Color(0xFF75655C))))
                : _link('Mandar outro código', _sendCode),
            _link('Trocar o e-mail', () => _go(AuthStep.email)),
          ]),
        ],
      AuthStep.dados => [
          _title('Falta pouco', 'Seu nome e uma senha para ${_email.text.trim()}.'),
          _msg(),
          AutofillGroup(
            child: Column(children: [
              TextField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                autofillHints: const [AutofillHints.name],
                textInputAction: TextInputAction.next,
                decoration: _deco('Seu nome'),
              ),
              const SizedBox(height: 12),
              _passField(label: 'Crie uma senha (8 ou mais)', submit: _create, fresh: true),
            ]),
          ),
          const SizedBox(height: 10),
          _check(_agree, (v) => setState(() => _agree = v), Wrap(children: [
            const Text('Li e aceito os '),
            InkWell(onTap: () => openUrl(context, _terms), child: const Text('Termos', style: TextStyle(color: Ac.brasa, fontWeight: FontWeight.w600, decoration: TextDecoration.underline))),
            const Text(' e a '),
            InkWell(onTap: () => openUrl(context, _privacy), child: const Text('Política de Privacidade', style: TextStyle(color: Ac.brasa, fontWeight: FontWeight.w600, decoration: TextDecoration.underline))),
            const Text('.'),
          ])),
          _check(_mkt, (v) => setState(() => _mkt = v), const Text('Quero receber por e-mail os cupons das lojas que eu favoritar (dá para parar quando quiser).')),
          const SizedBox(height: 12),
          _button('Criar conta', _create),
        ],
      AuthStep.esqueci => [
          _title('Esqueceu a senha?', 'Diga o e-mail da conta e mandamos um link para criar outra. Depois é só entrar aqui com ela.'),
          _msg(),
          _emailField(submit: _forgot),
          const SizedBox(height: 16),
          _button('Mandar o link', _forgot),
          const SizedBox(height: 10),
          Center(child: _link('Lembrei, voltar para entrar', () => _go(AuthStep.entrar))),
        ],
      AuthStep.enviado => [
          _title('Link a caminho', _note ?? 'Se esse e-mail tiver conta, o link chega em alguns minutos.'),
          const Text('Confira também a caixa de spam. O link abre no navegador; depois de criar a senha, volte aqui e entre.', style: TextStyle(color: Color(0xFF75655C), height: 1.45)),
          const SizedBox(height: 20),
          _button('Voltar para entrar', () => _go(AuthStep.entrar)),
        ],
    };
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 320),
      switchInCurve: const Cubic(.22, .8, .24, 1),
      transitionBuilder: (c, a) => FadeTransition(opacity: a, child: SlideTransition(position: Tween(begin: const Offset(0, .03), end: Offset.zero).animate(a), child: c)),
      child: Column(key: ValueKey(_step), crossAxisAlignment: CrossAxisAlignment.stretch, children: [...body, _foot()]),
    );
  }

  Widget _check(bool v, ValueChanged<bool> on, Widget label) => InkWell(
        onTap: () => on(!v),
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 32, height: 28, child: Checkbox(value: v, onChanged: (x) => on(x ?? false), activeColor: Ac.brasa, side: const BorderSide(color: Color(0xFF9C8678), width: 1.6))),
            const SizedBox(width: 6),
            Expanded(child: Padding(padding: const EdgeInsets.only(top: 4), child: DefaultTextStyle.merge(style: const TextStyle(fontSize: 14, height: 1.4, color: Color(0xFF4A3A31)), child: label))),
          ]),
        ),
      );
}

/// O arco com o balcão: no celular é o topo da tela; no Mac e no tablet, o lado direito.
class _Stage extends StatelessWidget {
  final GlobalKey sceneKey;
  final SceneDef scene;
  final Set<String> state;
  final bool wide;
  const _Stage({required this.sceneKey, required this.scene, required this.state, required this.wide});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: wide ? BorderRadius.circular(36) : const BorderRadius.vertical(bottom: Radius.circular(36)),
      child: DecoratedBox(
        decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFBDCCA), Color(0xFFF6BFA3)])),
        child: LayoutBuilder(builder: (context, box) {
          // a cena encosta embaixo; no celular, o balcão fica cortado pela borda do arco
          final h = wide ? box.maxHeight * .86 : box.maxHeight * 1.08;
          final w = h * scene.w / scene.h;
          return Stack(clipBehavior: Clip.hardEdge, children: [
            Positioned(
              left: (box.maxWidth - w) / 2,
              bottom: wide ? 0 : -h * .12,
              width: w,
              height: h,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 380),
                child: SceneView(scene, key: ValueKey(scene), state: state, embers: const Offset(113, 196), semantics: 'Ilustração: quem atende atrás do balcão, com a luminária acesa'),
              ),
            ),
            // marca do ponto da luminária para a luz da entrada sair dali
            Positioned(left: (box.maxWidth - w) / 2, bottom: wide ? 0 : -h * .12, width: w, height: h, child: IgnorePointer(child: SizedBox(key: sceneKey))),
          ]);
        }),
      ),
    );
  }
}
