import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../account.dart';
import '../api.dart';
import '../art/cenas.g.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/brand.dart';
import '../widgets/common.dart';
import 'auth_screen.dart';
import 'city_picker.dart';

const _privacy = 'https://acendia.com.br/central/documento?d=privacidade';
const _terms = 'https://acendia.com.br/central/documento?d=termos';
const _help = 'https://acendia.com.br/central/ajuda';
const _sell = 'https://acendia.com.br/?utm_source=app-guia&utm_medium=app';

/// Aba "Conta": quem entrou vê o crachá com o nome, os avisos das lojas, os dados e as saídas; quem não entrou vê o
/// balcão com o convite. Embaixo, o que era "Mais" (cidade, ajuda, privacidade, sobre).
class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});
  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  String _ver = '';

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform().then((p) => mounted ? setState(() => _ver = '${p.version} (${p.buildNumber})') : null);
    Account.i.refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListenableBuilder(
        listenable: Listenable.merge([Account.i, AppState.i]),
        builder: (context, _) {
          final a = Account.i;
          return CustomScrollView(slivers: [
            SliverAppBar(
              pinned: true,
              title: const Text('Conta'),
              actions: [if (a.signedIn) Padding(padding: const EdgeInsets.only(right: 12), child: Avatar(a.initials, size: 34))],
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
              sliver: SliverList.list(children: [
                Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 980), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  a.signedIn ? _me(context, a) : _guest(context),
                  const SizedBox(height: 18),
                  if (a.signedIn) ..._signedList(context, a),
                  ..._more(context),
                ]))),
              ]),
            ),
          ]);
        },
      ),
    );
  }

  Widget _guest(BuildContext context) => HeroCard(
        title: 'Sua conta Acendia',
        text: 'Um login para o guia e para as lojas da plataforma. As favoritas vão com você para qualquer aparelho, e os cupons das suas lojas chegam aqui.',
        scene: axEntrar,
        artMax: 250,
        actions: [
          FilledButton(onPressed: () => openAuth(context), child: const Text('Entrar')),
          OutlinedButton(
            onPressed: () => openAuth(context, start: AuthStep.email),
            style: OutlinedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Ac.carvao, side: const BorderSide(color: Color(0xFFE0CFC4))),
            child: const Text('Criar conta'),
          ),
        ],
      );

  Widget _me(BuildContext context, Account a) {
    final since = (a.me?['since'] ?? '').toString();
    return HeroCard(
      title: 'Olá, ${a.first}',
      text: a.email,
      scene: czConta,
      vars: {'nome': a.first, 'ini': a.initials, 'papel': since.length >= 4 ? 'Desde ${since.substring(0, 4)}' : 'Cliente'},
      lead: _pill(a.verified ? 'E-mail confirmado' : 'Falta confirmar o e-mail', a.verified),
      actions: [
        if (!a.verified)
          FilledButton(
            onPressed: () async {
              try {
                final m = await a.resend();
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
              } catch (e) {
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
              }
            },
            child: const Text('Mandar o link de novo'),
          ),
        OutlinedButton(
          onPressed: () => _edit(context, a),
          style: OutlinedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Ac.carvao, side: const BorderSide(color: Color(0xFFE0CFC4))),
          child: const Text('Editar meus dados'),
        ),
      ],
    );
  }

  Widget _pill(String t, bool ok) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: ok ? const Color(0xFFE3F1E8) : Colors.white, borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(ok ? Icons.check_circle_rounded : Icons.mark_email_unread_outlined, size: 16, color: ok ? Ac.aberta : Ac.brasa),
          const SizedBox(width: 6),
          Text(t, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: ok ? Ac.aberta : Ac.brasa)),
        ]),
      );

  List<Widget> _signedList(BuildContext context, Account a) => [
        _group(context, [
          _row(context, 'bell', 'Avisos das lojas', a.unread > 0 ? '${a.unread} novos' : 'Cupons das favoritas e respostas das lojas', () {
            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NoticesScreen()));
          }, badge: a.unread),
          _row(context, 'heart', 'Favoritas na conta', '${AppState.i.favs.length} lojas, em todos os seus aparelhos', null),
          _row(context, 'store', 'Lojas em que você entrou', 'Pedidos, endereços e o que cada loja recebe, no site', () => openUrl(context, (a.me?['web'] ?? 'https://acendia.com.br/conta').toString())),
        ]),
        const SizedBox(height: 14),
        _group(context, [
          _row(context, 'logout', 'Sair', 'Só deste aparelho', () async {
            await a.signOut();
            if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Você saiu da conta neste aparelho.')));
          }),
          _row(context, 'shield', 'Sair de todos os aparelhos', 'Para quando perder o celular ou usar um aparelho emprestado', () async {
            final ok = await _confirm(context, 'Sair de todos os aparelhos?', 'A conta fecha no app e no site em todos os lugares. Para voltar, é só entrar com a senha.', 'Sair de todos');
            if (ok) await a.signOut(all: true);
          }),
          _row(context, 'trash', 'Excluir a conta', 'Apaga a conta Acendia e as favoritas dela', () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DeleteAccountScreen())), danger: true),
        ]),
        const SizedBox(height: 22),
      ];

  List<Widget> _more(BuildContext context) => [
        Padding(padding: const EdgeInsets.fromLTRB(4, 0, 4, 8), child: Text('Mais', style: Theme.of(context).textTheme.titleLarge)),
        _group(context, [
          _row(context, 'pin', 'Cidade', AppState.i.city.isEmpty ? 'Todas as cidades' : AppState.i.cityName, () => pickCity(context)),
          _row(context, 'search', 'Apagar buscas recentes', AppState.i.recent.isEmpty ? 'Nenhuma busca guardada' : '${AppState.i.recent.length} guardadas neste aparelho', AppState.i.recent.isEmpty
              ? null
              : () async {
                  await AppState.i.clearRecent();
                  if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Buscas recentes apagadas.')));
                }),
        ]),
        const SizedBox(height: 14),
        HeroCard(
          dark: true,
          title: 'Tem uma loja na cidade?',
          text: 'Abra a vitrine na Acendia e ela aparece aqui para quem mora perto.',
          scene: czVitrine,
          artMax: 380,
          actions: [FilledButton(onPressed: () => openUrl(context, _sell), style: FilledButton.styleFrom(backgroundColor: Ac.chama, foregroundColor: Ac.carvao), child: const Text('Conhecer a Acendia'))],
        ),
        const SizedBox(height: 14),
        _group(context, [
          _row(context, 'headset', 'Central de ajuda', null, () => openUrl(context, _help)),
          _row(context, 'shield', 'Privacidade', null, () => openUrl(context, _privacy)),
          _row(context, 'doc', 'Termos de uso', null, () => openUrl(context, _terms)),
          _row(context, 'info', 'Sobre o app', _ver.isEmpty ? null : 'Versão $_ver', () => showAboutDialog(
                context: context,
                applicationName: 'Guia da cidade',
                applicationVersion: _ver,
                applicationIcon: const AcendiaMark(size: 40, animate: false),
                applicationLegalese: '© 2026 Acendia',
                children: const [
                  SizedBox(height: 12),
                  Text('As lojas do bairro com a vitrine aberta: produtos, ofertas, horário e o caminho até a porta. A compra é feita direto com a loja.'),
                ],
              )),
        ]),
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 18, 6, 0),
          child: Text(
            Account.i.signedIn
                ? 'Com a conta, o nome, o e-mail e as favoritas ficam na Acendia. A cidade e as buscas ficam só neste aparelho. A localização, quando você deixa, serve só para achar a cidade e as lojas mais perto e não sai do aparelho.'
                : 'Sem conta, a cidade, as favoritas e as buscas ficam só neste aparelho. A localização, quando você deixa, serve só para achar a cidade e as lojas mais perto e não sai do aparelho.',
            style: TextStyle(fontSize: 12.5, color: Theme.of(context).colorScheme.onSurfaceVariant, height: 1.45),
          ),
        ),
        if (!Api.base.contains('acendia.com.br'))
          Padding(padding: const EdgeInsets.fromLTRB(6, 8, 6, 0), child: Text('API: ${Api.base}', style: const TextStyle(fontSize: 11))),
      ];

  Widget _group(BuildContext context, List<Widget> rows) => Card(
        child: Column(children: [
          for (var k = 0; k < rows.length; k++) ...[if (k > 0) const Divider(indent: 64), rows[k]],
        ]),
      );

  Widget _row(BuildContext context, String icon, String title, String? sub, VoidCallback? onTap, {int badge = 0, bool danger = false}) {
    final cs = Theme.of(context).colorScheme;
    final c = danger ? const Color(0xFF9B2C22) : cs.onSurface;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 13, 14, 13),
        child: Row(children: [
          AcIcon(icon, size: 24, color: c, mark: danger ? c : Ac.chama),
          const SizedBox(width: 22),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15.5, color: c)),
              if (sub != null) Padding(padding: const EdgeInsets.only(top: 2), child: Text(sub, style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant))),
            ]),
          ),
          if (badge > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: Ac.brasa, borderRadius: BorderRadius.circular(12)),
              child: Text('$badge', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12)),
            ),
          if (onTap != null) Icon(Icons.chevron_right_rounded, color: cs.onSurfaceVariant),
        ]),
      ),
    );
  }

  Future<void> _edit(BuildContext context, Account a) async {
    final name = TextEditingController(text: a.name);
    final phone = TextEditingController(text: (a.me?['phone'] ?? '').toString());
    var mkt = a.me?['marketing'] == true;
    String? err;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(builder: (ctx, set) {
        return Padding(
          padding: EdgeInsets.fromLTRB(22, 0, 22, 22 + MediaQuery.viewInsetsOf(ctx).bottom),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Seus dados', style: Theme.of(ctx).textTheme.headlineSmall),
            const SizedBox(height: 6),
            Text('As lojas em que você entra com a conta recebem o nome e o telefone para o pedido.', style: TextStyle(color: Theme.of(ctx).colorScheme.onSurfaceVariant)),
            const SizedBox(height: 16),
            TextField(controller: name, textCapitalization: TextCapitalization.words, autofillHints: const [AutofillHints.name], decoration: const InputDecoration(labelText: 'Nome', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            TextField(controller: phone, keyboardType: TextInputType.phone, autofillHints: const [AutofillHints.telephoneNumber], decoration: const InputDecoration(labelText: 'Telefone com DDD (opcional)', border: OutlineInputBorder())),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: mkt,
              onChanged: (v) => set(() => mkt = v),
              title: const Text('Cupons das favoritas por e-mail'),
            ),
            if (err != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(err!, style: const TextStyle(color: Color(0xFF9B2C22)))),
            FilledButton(
              onPressed: () async {
                try {
                  await a.update(name.text.trim(), phone.text.trim(), mkt);
                  if (ctx.mounted) Navigator.pop(ctx);
                } catch (e) {
                  set(() => err = '$e');
                }
              },
              child: const Text('Salvar'),
            ),
          ]),
        );
      }),
    );
  }
}

Future<bool> _confirm(BuildContext context, String title, String text, String ok) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(text),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Voltar')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ok)),
      ],
    ),
  );
  return r == true;
}

/// Avisos das lojas para a pessoa (cupons novos das favoritas, respostas de reclamação, avisos da Acendia).
class NoticesScreen extends StatefulWidget {
  const NoticesScreen({super.key});
  @override
  State<NoticesScreen> createState() => _NoticesScreenState();
}

class _NoticesScreenState extends State<NoticesScreen> {
  late Future<List<Map<String, dynamic>>> _f = Account.i.notifs();

  @override
  void initState() {
    super.initState();
    _f.then((_) => Account.i.markRead(), onError: (_) {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Avisos')),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _f,
        builder: (context, s) {
          if (s.connectionState != ConnectionState.done) return const ListSkeleton();
          if (s.hasError) {
            return SceneEmpty(
              scene: axEntrar,
              state: const {'oops', 'er:rede'},
              title: 'Os avisos não vieram',
              text: '${s.error}',
              action: OutlinedButton(onPressed: () => setState(() => _f = Account.i.notifs()), child: const Text('Tentar de novo')),
            );
          }
          final items = s.data!;
          if (items.isEmpty) {
            return const SceneEmpty(
              scene: czAvisos,
              maxArt: 420,
              title: 'Nenhum aviso por enquanto',
              text: 'Quando uma loja favorita publicar um cupom ou responder você, o aviso aparece aqui.',
            );
          }
          return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Column(children: [
                  const HeroCard(title: 'Avisos', text: 'Cupons das suas favoritas, respostas das lojas e recados da Acendia.', scene: czAvisos, artMax: 360),
                  const SizedBox(height: 14),
                  Card(
                    child: Column(children: [
                      for (var k = 0; k < items.length; k++) ...[
                        if (k > 0) const Divider(indent: 64),
                        _notice(context, items[k]),
                      ],
                    ]),
                  ),
                ]),
              ),
            ),
          ]);
        },
      ),
    );
  }

  Widget _notice(BuildContext context, Map<String, dynamic> n) {
    final cs = Theme.of(context).colorScheme;
    final icon = switch (n['cat']) { 'ofertas' => 'cupom', 'lojas' => 'store', _ => 'bell' };
    final url = n['url'] as String?;
    return InkWell(
      onTap: url == null ? null : () => openUrl(context, url),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: n['read'] == true ? cs.surfaceContainerHighest : Ac.brilho, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: AcIcon(icon, size: 20, color: Ac.brasa, mark: Ac.chama),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text((n['title'] ?? '').toString(), style: TextStyle(fontWeight: n['read'] == true ? FontWeight.w500 : FontWeight.w700))),
                Text((n['when'] ?? '').toString(), style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
              ]),
              const SizedBox(height: 3),
              Text((n['body'] ?? '').toString(), style: TextStyle(color: cs.onSurfaceVariant, height: 1.35)),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// Excluir a conta: a porta de enrolar descendo, o que some e o que fica, e a senha para confirmar.
class DeleteAccountScreen extends StatefulWidget {
  const DeleteAccountScreen({super.key});
  @override
  State<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends State<DeleteAccountScreen> {
  final _pass = TextEditingController();
  bool _busy = false, _show = false;
  String? _err;

  @override
  void dispose() {
    _pass.dispose();
    super.dispose();
  }

  Future<void> _go() async {
    if (_pass.text.isEmpty) return setState(() => _err = 'Digite a senha da conta.');
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      await Account.i.delete(_pass.text);
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sua conta Acendia foi excluída. As favoritas continuam neste aparelho.')));
    } catch (e) {
      setState(() => _err = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Excluir a conta')),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 32), children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const HeroCard(title: 'Até logo?', text: 'Antes de fechar a porta, veja o que acontece.', scene: czSair, artMax: 360),
              const SizedBox(height: 18),
              _li(context, 'Some', 'A conta Acendia, as favoritas guardadas nela, os avisos e o acesso às lojas com este login.'),
              _li(context, 'Fica com cada loja', 'Os pedidos e o cadastro que você tem em cada loja. Para apagar lá, use Minha conta no site da loja.'),
              _li(context, 'Fica guardado', 'A prova de que você aceitou os termos, como a lei pede.'),
              const SizedBox(height: 16),
              TextField(
                controller: _pass,
                obscureText: !_show,
                autofillHints: const [AutofillHints.password],
                onSubmitted: (_) => _go(),
                decoration: InputDecoration(
                  labelText: 'Senha da conta',
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(onPressed: () => setState(() => _show = !_show), tooltip: _show ? 'Esconder a senha' : 'Mostrar a senha', icon: Icon(_show ? Icons.visibility_off_outlined : Icons.visibility_outlined)),
                ),
              ),
              if (_err != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(_err!, style: const TextStyle(color: Color(0xFF9B2C22)))),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _busy ? null : _go,
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFF9B2C22), foregroundColor: Colors.white, minimumSize: const Size.fromHeight(50)),
                child: _busy ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white)) : const Text('Excluir a minha conta'),
              ),
              const SizedBox(height: 10),
              Text('Não lembra a senha? Saia e use "Esqueci a senha" na tela de entrar.', style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13)),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _li(BuildContext context, String t, String d) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Padding(padding: EdgeInsets.only(top: 3), child: AcendiaMark(size: 16, animate: false)),
          const SizedBox(width: 12),
          Expanded(child: Text.rich(TextSpan(children: [TextSpan(text: '$t: ', style: const TextStyle(fontWeight: FontWeight.w700)), TextSpan(text: d)]), style: const TextStyle(height: 1.4))),
        ]),
      );
}
