import 'package:material_ui/material_ui.dart';

import 'package:flutter/services.dart';

import '../account.dart';
import '../api.dart';
import '../art/street.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/brand.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';
import 'account_screen.dart';
import 'auth_screen.dart';
import 'city_picker.dart';
import 'search_screen.dart';
import 'stores_screen.dart';
import 'today_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onOffers, required this.onAccount});
  final VoidCallback onOffers;
  final VoidCallback onAccount;
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  ApiResult? _r;
  ApiError? _err;
  bool _loading = true;
  String _for = '';

  @override
  void initState() {
    super.initState();
    AppState.i.addListener(_cityChanged);
    _load();
  }

  @override
  void dispose() {
    AppState.i.removeListener(_cityChanged);
    super.dispose();
  }

  void _cityChanged() {
    if (_for != AppState.i.city) _load();
  }

  Future<void> _load({bool fresh = false}) async {
    _for = AppState.i.city;
    setState(() => _loading = _r == null);
    try {
      final r = await Api.i.get('inicio', q: {'cidade': _for}, fresh: fresh);
      AppState.i.setCatalog(r);
      for (final s in r.list('stores')) {
        AppState.i.refreshFav(s);
      }
      if (mounted) setState(() => (_r = r, _err = null, _loading = false));
    } on ApiError catch (e) {
      if (mounted) setState(() => (_err = e, _loading = false));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RefreshIndicator(
        color: Ac.brasa,
        onRefresh: () => _load(fresh: true),
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _HomeTop(r: _r, onAccount: widget.onAccount)),
            if (_r?.stale == true)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: StaleBar(savedAt: _r!.savedAt),
                ),
              ),
            ..._body(context),
            const SliverToBoxAdapter(child: SizedBox(height: 32)),
          ],
        ),
      ),
    );
  }

  List<Widget> _body(BuildContext context) {
    if (_loading) return const [SliverToBoxAdapter(child: ListSkeleton(n: 3))];
    if (_err != null && _r == null) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyState(
            title: _err!.offline ? 'Sem internet por aqui' : 'O guia não abriu',
            text: _err!.message,
            action: 'Tentar de novo',
            onAction: () => _load(fresh: true),
          ),
        ),
      ];
    }
    final r = _r!;
    final segs = r.list('segments');
    final stores = r.list('stores');
    final deals = r.list('deals');
    final today = (r.data['today_n'] ?? 0) as int;
    if (stores.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyState(
            title: 'Ainda não tem loja do guia aqui',
            text: 'As lojas entram no guia quando abrem a vitrine na Acendia. Enquanto isso, veja as de outras cidades.',
            action: 'Ver todas as cidades',
            onAction: () => AppState.i.setCity('', ''),
          ),
        ),
      ];
    }
    final w = MediaQuery.sizeOf(context).width;
    return [
      SliverToBoxAdapter(
        child: SizedBox(
          height: 104,
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
            scrollDirection: Axis.horizontal,
            itemCount: segs.length,
            separatorBuilder: (_, _) => const SizedBox(width: 14),
            itemBuilder: (context, k) => _SegButton(segs[k]),
          ),
        ),
      ),
      if (today > 0)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: _TodayBanner(
              n: today,
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TodayScreen())),
            ),
          ),
        ),
      if (deals.isNotEmpty) ...[
        SliverToBoxAdapter(
          child: Section('Ofertas valendo', action: 'Ver todas', onAction: widget.onOffers),
        ),
        SliverToBoxAdapter(
          child: SizedBox(
            height: deals.any((d) => d['type'] == 'product') ? 300 : 196,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              scrollDirection: Axis.horizontal,
              itemCount: deals.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (_, k) => Align(
                alignment: Alignment.topCenter,
                child: DealCard(deals[k], width: deals[k]['type'] == 'product' ? 172 : 260),
              ),
            ),
          ),
        ),
      ],
      SliverToBoxAdapter(
        child: Section(
          AppState.i.city.isEmpty ? 'Lojas do guia' : 'Lojas de ${AppState.i.cityName}',
          sub: '${r.data['stores_n']} ${r.data['stores_n'] == 1 ? 'loja com vitrine aberta' : 'lojas com vitrine aberta'}',
          action: (r.data['stores_n'] as int) > stores.length ? 'Ver todas' : null,
          onAction: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const StoresScreen())),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        sliver: SliverGrid(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: w > 1100 ? 3 : (w > 700 ? 2 : 1),
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            mainAxisExtent: w > 700 ? 300 : ((w - 40) * 8 / 16 + 96),
          ),
          delegate: SliverChildBuilderDelegate((_, k) => StoreCard(stores[k], compact: w > 700), childCount: stores.length),
        ),
      ),
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 0),
          child: Text(
            'A compra é feita na própria loja, com o preço dela. O guia não cobra nada de quem compra.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
        ),
      ),
    ];
  }
}

class _SegButton extends StatelessWidget {
  const _SegButton(this.s);
  final Map<String, dynamic> s;
  @override
  Widget build(BuildContext context) {
    final c = Ac.hex(s['color'] as String?);
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => StoresScreen(segment: s))),
      child: SizedBox(
        width: 76,
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(18)),
              alignment: Alignment.center,
              child: SegMark(s['mark'] as String?, size: 26, color: Ac.on(c)),
            ),
            const SizedBox(height: 6),
            Text(
              s['name'] as String,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class _TodayBanner extends StatelessWidget {
  const _TodayBanner({required this.n, required this.onTap});
  final int n;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return Material(
      color: Ac.carvao,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Icon(Icons.shopping_bag_outlined, color: Ac.chama, size: 30),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Reserve e busque hoje',
                      style: TextStyle(color: Colors.white, fontFamily: Ac.display, fontWeight: FontWeight.w600, fontSize: 18),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      n == 1 ? '1 loja separa a peça para você passar e pegar.' : '$n lojas separam a peça para você passar e pegar.',
                      style: const TextStyle(color: Color(0xFFD9D4CD), fontSize: 13),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}


/// Topo do início: o logo, a saudação da hora, a busca e a rua com as lojas da cidade (céu de dia, de tarde ou de noite).
class _HomeTop extends StatelessWidget {
  const _HomeTop({required this.r, required this.onAccount});
  final ApiResult? r;
  final VoidCallback onAccount;

  @override
  Widget build(BuildContext context) {
    final period = streetPeriod();
    final night = period == 'noite';
    final c = StreetColors.of(period);
    final ink = night ? Colors.white : Ac.carvao;
    final ink2 = night ? const Color(0xFFCFC6BD) : const Color(0xFF5F5048);
    final st = AppState.i;
    final stores = r?.list('stores') ?? const <Map<String, dynamic>>[];
    final open = stores.where((s) => (s['open'] as Map?)?['state'] == 'open').length;
    final n = (r?.data['stores_n'] as int?) ?? stores.length;
    final h = DateTime.now().hour;
    final hello = night ? 'Boa noite' : (h < 12 ? 'Bom dia' : 'Boa tarde');
    final place = st.city.isEmpty ? 'todas as cidades' : st.cityName;
    final sub = r == null
        ? 'Abrindo a rua das lojas de $place.'
        : (n == 0
            ? 'A rua de $place ainda está esperando a primeira loja.'
            : (open > 0 ? '$open ${open == 1 ? 'loja está' : 'lojas estão'} de porta aberta agora em $place.' : '$n ${n == 1 ? 'loja' : 'lojas'} de $place com a vitrine no guia.'));
    final shops = [
      for (final s in stores.take(10))
        StreetShop(
          slug: s['slug'] as String,
          name: s['name'] as String,
          mark: (st.segments[s['segment']]?['mark'] as String?) ?? 'M50 4C62 20 80 38 80 60C80 80 66 96 50 96C34 96 20 82 20 63C20 50 27 41 33 34C34 42 37 47 41 50C40 34 43 18 50 4Z',
          color: Ac.hex(s['color'] as String?),
          accent: Ac.hex(s['accent'] as String?, Ac.chama),
          open: (s['open'] as Map?)?['state'] == 'open' || s['open'] == null,
        ),
    ];
    final w = MediaQuery.sizeOf(context).width;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: night ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: ListenableBuilder(
        listenable: Account.i,
        builder: (context, _) {
          final a = Account.i;
          return ColoredBox(
            color: c.sky1,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 10, 0),
                  child: Row(children: [
                    if (w < 840) AcWordmark(height: 24, light: night) else const SizedBox(height: 44),
                    const Spacer(),
                    TopIcon('search', tooltip: 'Buscar', color: ink, onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SearchScreen()))),
                    TopIcon('bell', tooltip: 'Avisos', color: ink, badge: a.unread, onTap: () async {
                      if (!a.signedIn && !await openAuth(context, reason: 'Entre para ver os avisos das suas lojas: cupom novo das favoritas e respostas.')) return;
                      if (context.mounted) Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NoticesScreen()));
                    }),
                    Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: Semantics(
                        button: true,
                        label: a.signedIn ? 'Minha conta' : 'Entrar',
                        child: InkResponse(onTap: onAccount, radius: 24, child: Padding(padding: const EdgeInsets.all(4), child: Avatar(a.initials, size: 34))),
                      ),
                    ),
                  ]),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => pickCity(context),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(10, 6, 6, 6),
                      decoration: BoxDecoration(color: night ? Colors.white.withValues(alpha: .1) : Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: night ? Colors.white24 : const Color(0xFFEADFD6))),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        AcIcon('pin', size: 18, color: ink, mark: Ac.chama),
                        const SizedBox(width: 6),
                        Text(st.city.isEmpty ? 'Todas as cidades' : st.cityName, style: TextStyle(fontWeight: FontWeight.w600, color: ink)),
                        Icon(Icons.expand_more_rounded, size: 20, color: ink),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(a.signedIn ? '$hello, ${a.first}.' : '$hello.',
                      style: TextStyle(fontFamily: Ac.display, fontWeight: FontWeight.w600, fontSize: w < 380 ? 30 : 36, height: 1.02, letterSpacing: -1, color: ink)),
                  const SizedBox(height: 6),
                  Text(sub, style: TextStyle(fontSize: 15.5, height: 1.4, color: ink2)),
                  const SizedBox(height: 16),
                  Hero(
                    tag: 'busca',
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SearchScreen())),
                        child: Container(
                          height: 54,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          decoration: BoxDecoration(
                            color: night ? const Color(0xFF2A2522) : Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: night ? null : [BoxShadow(color: const Color(0xFF50240F).withValues(alpha: .08), blurRadius: 18, offset: const Offset(0, 6))],
                          ),
                          child: Row(children: [
                            AcIcon('search', size: 22, color: ink2, mark: Ac.chama),
                            const SizedBox(width: 10),
                            Text('Loja, produto ou cupom', style: TextStyle(color: ink2, fontSize: 15.5)),
                          ]),
                        ),
                      ),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 8),
              StreetView(
                shops: shops,
                period: period,
                height: w < 380 ? 214 : 244,
                onTap: (s) {
                  final m = stores.firstWhere((x) => x['slug'] == s.slug);
                  openStore(context, m);
                },
              ),
            ]),
          );
        },
      ),
    );
  }
}
